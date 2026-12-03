import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_key.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
import 'package:flutter_workshop_front/models/types_brands_models/type_brand_model_input.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_devices_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/duplicate_notice_chip.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/duplicate_physical_device_modal.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/new_order_for_device_modal.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/physical_device_card.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/unify_devices_modal.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:provider/provider.dart';

class CustomerDevicesSection extends StatefulWidget {
  final int customerId;
  final CustomerDevicesController? controller;

  const CustomerDevicesSection({
    super.key,
    required this.customerId,
    this.controller,
  });

  @override
  State<CustomerDevicesSection> createState() => _CustomerDevicesSectionState();
}

class _CustomerDevicesSectionState extends State<CustomerDevicesSection> {
  late final CustomerDevicesController _controller;
  late final bool _ownsController;
  final Set<String> _dismissedDuplicateSignatures = {};
  final Set<int> _expandedDeviceIds = {};

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = CustomerDevicesController(
        customerId: widget.customerId,
        customerDeviceRepository: context.read<CustomerDeviceRepository>(),
      );
      _ownsController = true;
      unawaited(_controller.load());
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _toggleExpand(CustomerDeviceSummary device) {
    final willExpand = !_expandedDeviceIds.contains(device.id);
    setState(() {
      if (willExpand) {
        _expandedDeviceIds.add(device.id);
      } else {
        _expandedDeviceIds.remove(device.id);
      }
    });
    if (willExpand) {
      unawaited(_controller.loadDeviceDetail(device.id));
    }
  }

  void _dismissDuplicateGroup(String signature) {
    setState(() {
      _dismissedDuplicateSignatures.add(signature);
    });
    SnackBarUtil().hideCurrent();
    SnackBarUtil().showInfo(
      'Aviso pulado por agora (vale apenas nesta sessão e volta ao recarregar a página).',
    );
  }

  Future<void> _openUnifyModal(CustomerDuplicateGroup group) async {
    final targetId = await UnifyDevicesModal.show(context, group: group);
    if (!mounted || targetId == null) return;

    final sourceIds = group.devices
        .where((d) => d.id != targetId)
        .map((d) => d.id)
        .toList();
    if (sourceIds.isEmpty) return;

    final merged = await _controller.mergeDevices(
      targetId: targetId,
      sourceIds: sourceIds,
    );
    if (!mounted || !merged) return;

    setState(() {
      _expandedDeviceIds.add(targetId);
    });
    unawaited(_controller.loadDeviceDetail(targetId, force: true));
  }

  Future<void> _handleNewOrder(CustomerDeviceSummary device) async {
    if (device.disposed || device.hasOpenOrder) return;
    final serviceOrderRepo = _tryReadServiceOrderRepository();
    final notifyOptions = await _loadNotifyOptions(serviceOrderRepo);
    if (!mounted) return;
    final result = await NewOrderForDeviceModal.show(
      context,
      device: device,
      canNotify: notifyOptions.canNotify,
      customerPhones: notifyOptions.phones,
    );
    if (!mounted || result == null) return;

    if (serviceOrderRepo == null) {
      WsNavigator.pushNewServiceOrder(context);
      return;
    }

    final input = CreateServiceOrderInput(
      customerDeviceId: device.id,
      problem: result.problem,
      observation: result.notes,
      budgetFee: result.budgetFee,
      urgency: result.hasUrgency,
      revision: result.isRevision,
      originOrderId: result.originOrderId,
      warrantyDays: result.warrantyDays,
      accessories: result.accessories,
      notifyCustomer: result.notifyCustomer,
      notifyPhoneId: result.notifyPhoneId,
    );

    final idempotencyKey =
        'customer-${widget.customerId}-device-${device.id}-${DateTime.now().microsecondsSinceEpoch}';

    final openResult = await serviceOrderRepo.open(
      input,
      idempotencyKey: idempotencyKey,
    );
    if (!mounted) return;

    switch (openResult) {
      case Ok(:final value):
        SnackBarUtil().hideCurrent();
        SnackBarUtil().showSuccess(
          'OS #${value.id} criada no aparelho ${device.code} '
          '(${device.displayName}).',
        );
        await _controller.load();
        if (!mounted) return;
        setState(() {
          _expandedDeviceIds.add(device.id);
        });
        unawaited(_controller.loadDeviceDetail(device.id, force: true));
      case Err(:final failure):
        SnackBarUtil().hideCurrent();
        SnackBarUtil().showError(
          failure.messageOr('Não foi possível abrir a OS.'),
        );
    }
  }

  /// Template `SERVICE_ORDER_CREATED` e telefones do cliente para a opção de
  /// confirmação por WhatsApp do modal (WORKS-20). Falhas só escondem a opção
  /// (template) ou reduzem o seletor ao "Telefone principal" (telefones).
  Future<({bool canNotify, List<CustomerPhones> phones})> _loadNotifyOptions(
    ServiceOrderRepository? serviceOrderRepo,
  ) async {
    const none = (canNotify: false, phones: <CustomerPhones>[]);
    if (serviceOrderRepo == null) return none;
    final template = await serviceOrderRepo.getNotificationTemplate(
      NotificationTemplateKey.serviceOrderCreated.apiValue,
    );
    final enabled = switch (template) {
      Ok(:final value) => value.enabled,
      Err() => false,
    };
    if (!enabled || !mounted) return none;
    final customerRepo = _tryReadCustomerRepository();
    if (customerRepo == null) {
      return (canNotify: true, phones: <CustomerPhones>[]);
    }
    final customer = await customerRepo.getCustomer(widget.customerId);
    final phones = switch (customer) {
      Ok(:final value) => [
        for (final phone in value.phones)
          CustomerPhones(
            id: phone.idCellphone,
            number: phone.number,
            isMain: phone.main,
            name: phone.name,
          ),
      ],
      Err() => <CustomerPhones>[],
    };
    return (canNotify: true, phones: phones);
  }

  CustomerRepository? _tryReadCustomerRepository() {
    try {
      return context.read<CustomerRepository>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  ServiceOrderRepository? _tryReadServiceOrderRepository() {
    try {
      return context.read<ServiceOrderRepository>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _handleAddSimilarDevice(CustomerDeviceSummary template) async {
    final result = await DuplicatePhysicalDeviceModal.show(
      context,
      template: template,
    );
    if (!mounted || result == null) return;

    final input = CreateCustomerDeviceInput(
      customerId: widget.customerId,
      typeBrandModel: TypeBrandModelInput(
        type: template.typeName,
        brand: template.brandName,
        model: template.modelName,
      ),
      colors: result.colors,
      label: result.label,
      serialNumber: result.serialNumber,
      physicalNotes: result.physicalNotes,
    );
    final created = await _controller.createDevice(input);
    if (!mounted || created == null) return;

    CustomerDeviceSummary? newDevice;
    for (final device in _controller.devices) {
      if (device.id == created.id) {
        newDevice = device;
        break;
      }
    }
    if (newDevice == null) return;

    // Encadeia direto para "+ Nova OS" do aparelho recém-criado.
    await _handleNewOrder(newDevice);
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<CustomerDevicesController>(
        child: Consumer<CustomerDevicesController>(
          builder: (context, controller, _) {
            // Grupos completos (antes das dispensas) separados dos visíveis:
            // ao pular um aviso, o chip some de vez na sessão em vez de cair no
            // fallback de contagem abaixo.
            final allDuplicateGroups = CustomerDuplicateGroup.fromDevices(
              controller.devices,
            );
            final duplicateGroups = allDuplicateGroups
                .where(
                  (g) => !_dismissedDuplicateSignatures.contains(g.signature),
                )
                .toList();

            return Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: WsSpacing.md,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Aparelhos do Cliente',
                            style: WsTextStyles.sectionTitle,
                          ),
                          if (duplicateGroups.isNotEmpty)
                            DuplicateNoticeChip(
                              groups: duplicateGroups,
                              onUnify: (g) => unawaited(_openUnifyModal(g)),
                              onDismiss: (g) =>
                                  _dismissDuplicateGroup(g.signature),
                              onOpenAllDuplicates: () =>
                                  WsNavigator.pushDuplicateMerge(context),
                            )
                          else if (allDuplicateGroups.isEmpty &&
                              controller.duplicateDevicesCount > 0)
                            Semantics(
                              identifier: 'customerDetail.duplicatesChip',
                              button: true,
                              child: Material(
                                color: Colors.amber.shade50,
                                shape: StadiumBorder(
                                  side: BorderSide(
                                    color: Colors.amber.shade300,
                                  ),
                                ),
                                child: InkWell(
                                  customBorder: const StadiumBorder(),
                                  onTap: () =>
                                      WsNavigator.pushDuplicateMerge(context),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      spacing: 6,
                                      children: [
                                        Icon(
                                          Icons.merge_type,
                                          size: 16,
                                          color: Colors.amber.shade900,
                                        ),
                                        Text(
                                          '${controller.duplicateDevicesCount} possível(is) duplicado(s)',
                                          style: WsTextStyles.body2.copyWith(
                                            color: Colors.amber.shade900,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          '· Revisar',
                                          style: WsTextStyles.body2.copyWith(
                                            color: Colors.amber.shade900,
                                            decoration:
                                                TextDecoration.underline,
                                            decorationColor:
                                                Colors.amber.shade900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      Semantics(
                        identifier: 'customerDetail.newOrderButton',
                        button: true,
                        child: FilledButton.icon(
                          onPressed: () => WsNavigator.pushNewServiceOrder(
                            context,
                            customerId: widget.customerId,
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Nova OS'),
                        ),
                      ),
                    ],
                  ),
                  if (controller.mergeCommand.error case final failure?)
                    _MergeFailureBanner(failure: failure),
                  if (controller.isLoading && controller.devices.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (controller.devices.isEmpty)
                    const EmptyListWidget(
                      message: 'Nenhum aparelho cadastrado para este cliente.',
                    )
                  else
                    for (final device in controller.devices)
                      PhysicalDeviceCard(
                        device: device,
                        isExpanded: _expandedDeviceIds.contains(device.id),
                        isLoadingOrders: controller.isLoadingDetail(device.id),
                        expandedOrders: controller.detailFor(device.id)?.orders,
                        onToggleExpand: () => _toggleExpand(device),
                        onNewOrder: () => unawaited(_handleNewOrder(device)),
                        onAddSimilar: () =>
                            unawaited(_handleAddSimilarDevice(device)),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// R54: falha ao unificar aparelhos precisa chegar ao usuário **na tela**.
///
/// O `GlobalErrorInterceptor` já mostra `5xx`/rede num snackbar, mas ele some
/// em 3 s (e o `emitFailure` do controller se cala quando `shownGlobally`);
/// o banner fica visível até a próxima tentativa, que limpa o `Command`.
class _MergeFailureBanner extends StatelessWidget {
  final AppFailure failure;

  const _MergeFailureBanner({required this.failure});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'customerDetail.mergeError',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 18, color: Colors.red.shade800),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                failure.messageOr(
                  'Não foi possível unificar os aparelhos. Tente novamente.',
                ),
                style: WsTextStyles.body2.copyWith(
                  color: Colors.red.shade900,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
