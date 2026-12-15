import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/types_brands_models/type_brand_model_input.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_devices_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/duplicate_notice_chip.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/duplicate_physical_device_modal.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/physical_device_card.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/unify_devices_modal.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

class CustomerDevicesSection extends StatefulWidget {
  final int customerId;
  final CustomerDevicesController? controller;

  /// Layout compacto do celular (Stitch "Detalhe do Cliente — Mobile").
  final bool compact;

  const CustomerDevicesSection({
    super.key,
    required this.customerId,
    this.controller,
    this.compact = false,
  });

  @override
  State<CustomerDevicesSection> createState() => _CustomerDevicesSectionState();
}

class _CustomerDevicesSectionState extends State<CustomerDevicesSection>
    with RefreshOnReturn<CustomerDevicesSection> {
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

  /// Atualiza os aparelhos e o histórico dos cards que estavam expandidos.
  /// Quando o controller vem da página, ela já dispara o `load`; aqui só os
  /// detalhes são forçados para não repetir a requisição da lista.
  @override
  Future<void> refreshOnReturn() async {
    if (_ownsController) await _controller.load();
    await Future.wait([
      for (final deviceId in _expandedDeviceIds)
        _controller.loadDeviceDetail(deviceId, force: true),
    ]);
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

  /// Abre a Nova OS já contextualizada com o cliente e o aparelho físico do
  /// card, direto no formulário da OS (o modal antigo duplicava os campos).
  void _handleNewOrder(CustomerDeviceSummary device) {
    if (device.disposed || device.hasOpenOrder) return;
    unawaited(
      WsNavigator.pushNewServiceOrder(
        context,
        customerId: widget.customerId,
        customerDeviceId: device.id,
        startAtOrderStep: true,
      ),
    );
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
    _handleNewOrder(newDevice);
  }

  Widget _sectionHeader(
    BuildContext context,
    CustomerDevicesController controller,
    List<CustomerDuplicateGroup> allDuplicateGroups,
    List<CustomerDuplicateGroup> duplicateGroups,
  ) {
    if (widget.compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.sm,
        children: [
          Text(
            'Aparelhos do Cliente',
            style: WsTextStyles.headlineMd.copyWith(
              color: WsColors.textPrimary,
            ),
          ),
          if (duplicateGroups.isNotEmpty)
            DuplicateNoticeChip(
              groups: duplicateGroups,
              onUnify: (g) => unawaited(_openUnifyModal(g)),
              onDismiss: (g) => _dismissDuplicateGroup(g.signature),
              onOpenAllDuplicates: () =>
                  WsNavigator.pushDuplicateMerge(context),
            )
          else if (allDuplicateGroups.isEmpty &&
              controller.duplicateDevicesCount > 0)
            DuplicateNoticePill(
              semanticsIdentifier: 'customerDetail.duplicatesChip',
              label:
                  '${controller.duplicateDevicesCount} possível(is) duplicado(s)',
              actionLabel: '· Revisar',
              onTap: () => WsNavigator.pushDuplicateMerge(context),
            ),
        ],
      );
    }
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: WsSpacing.md,
      runSpacing: WsSpacing.sm,
      children: [
        Wrap(
          spacing: WsSpacing.md,
          runSpacing: WsSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Aparelhos do Cliente',
              style: WsTextStyles.headlineMd.copyWith(
                color: WsColors.textPrimary,
              ),
            ),
            if (duplicateGroups.isNotEmpty)
              DuplicateNoticeChip(
                groups: duplicateGroups,
                onUnify: (g) => unawaited(_openUnifyModal(g)),
                onDismiss: (g) => _dismissDuplicateGroup(g.signature),
                onOpenAllDuplicates: () =>
                    WsNavigator.pushDuplicateMerge(context),
              )
            else if (allDuplicateGroups.isEmpty &&
                controller.duplicateDevicesCount > 0)
              DuplicateNoticePill(
                semanticsIdentifier: 'customerDetail.duplicatesChip',
                label:
                    '${controller.duplicateDevicesCount} possível(is) duplicado(s)',
                actionLabel: '· Revisar',
                onTap: () => WsNavigator.pushDuplicateMerge(context),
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
            icon: const Icon(Symbols.add, size: 18),
            label: const Text('Nova OS'),
          ),
        ),
      ],
    );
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
            final loadFailure = controller.loadCommand.error;
            final mergeFailure = controller.mergeCommand.error;

            final Widget body;
            if (controller.isLoading && controller.devices.isEmpty) {
              body = const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              );
            } else if (loadFailure != null && controller.devices.isEmpty) {
              body = _DangerBanner(
                semanticsIdentifier: 'customerDetail.devicesError',
                message: loadFailure.messageOr(
                  'Não foi possível carregar os aparelhos do cliente.',
                ),
                retrySemanticsIdentifier: 'customerDetail.devices.retry',
                onRetry: () => unawaited(controller.load()),
              );
            } else if (controller.devices.isEmpty) {
              body = _EmptyDevicesState(compact: widget.compact);
            } else {
              body = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: widget.compact ? WsSpacing.md : WsSpacing.lg,
                children: [
                  for (final device in controller.devices)
                    PhysicalDeviceCard(
                      device: device,
                      compact: widget.compact,
                      isExpanded: _expandedDeviceIds.contains(device.id),
                      isLoadingOrders: controller.isLoadingDetail(device.id),
                      expandedOrders: controller.detailFor(device.id)?.orders,
                      ordersError: controller.detailErrorFor(device.id),
                      onRetryOrders: () => unawaited(
                        controller.loadDeviceDetail(device.id, force: true),
                      ),
                      onToggleExpand: () => _toggleExpand(device),
                      onAddSimilar: () =>
                          unawaited(_handleAddSimilarDevice(device)),
                    ),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: widget.compact ? WsSpacing.md : WsSpacing.lg,
              children: [
                _sectionHeader(
                  context,
                  controller,
                  allDuplicateGroups,
                  duplicateGroups,
                ),
                if (mergeFailure != null)
                  _DangerBanner(
                    semanticsIdentifier: 'customerDetail.mergeError',
                    message: mergeFailure.messageOr(
                      'Não foi possível unificar os aparelhos. Tente novamente.',
                    ),
                  ),
                body,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyDevicesState extends StatelessWidget {
  final bool compact;

  const _EmptyDevicesState({this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: compact
          ? const EdgeInsets.all(WsSpacing.xl)
          : const EdgeInsets.all(WsSpacing.lg),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(
          compact ? WsRadius.md : WsRadius.sm,
        ),
        border: Border.all(
          color: compact ? WsColors.border : WsColors.borderStrong,
        ),
      ),
      child: Text(
        'Nenhum aparelho cadastrado para este cliente.',
        textAlign: TextAlign.center,
        style: WsTextStyles.bodySm.copyWith(
          color: compact ? WsColors.textMuted : WsColors.textSecondary,
        ),
      ),
    );
  }
}

/// Falha de carga/aparelhos com faixa danger-soft do DS. Quando [onRetry]
/// existe, oferece a ação de tentar novamente.
class _DangerBanner extends StatelessWidget {
  final String semanticsIdentifier;
  final String message;
  final String? retrySemanticsIdentifier;
  final VoidCallback? onRetry;

  const _DangerBanner({
    required this.semanticsIdentifier,
    required this.message,
    this.retrySemanticsIdentifier,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final retry = onRetry;
    return Semantics(
      identifier: semanticsIdentifier,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(WsSpacing.md),
        decoration: BoxDecoration(
          color: WsColors.dangerTint,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          border: Border.all(color: WsColors.dangerBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.sm,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Symbols.error_outline,
                size: 18,
                color: WsColors.danger,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: WsSpacing.sm,
                children: [
                  Text(
                    message,
                    style: WsTextStyles.bodySm.copyWith(
                      color: WsColors.danger,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (retry != null)
                    Semantics(
                      identifier: retrySemanticsIdentifier,
                      button: true,
                      child: OutlinedButton.icon(
                        onPressed: retry,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: const Size(0, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: WsTextStyles.labelMd.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        icon: const Icon(Symbols.refresh, size: 14),
                        label: const Text('Tentar novamente'),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
