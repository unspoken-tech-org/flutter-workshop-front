import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/types_brands_models/type_brand_model_input.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/customer_step_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/device_step_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/order_step_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/step_indicator_bar.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/widgets/service_order/notify_customer_controls.dart';
import 'package:provider/provider.dart';

class NewServiceOrderPage extends StatefulWidget {
  static const String route = 'new_service_order';

  /// Cliente já selecionado ao abrir a página (D-17, `/service-orders/new?customerId=`).
  final int? customerId;

  /// Aparelho físico que originou a abertura, pré-selecionado no Passo 2 (A13).
  final int? customerDeviceId;

  /// OS entregue que deve ser sugerida como origem da revisão (A13).
  final int? originOrderId;

  /// Abre direto no Passo 3 (dados da OS) quando o cliente e o aparelho da rota
  /// já estão definidos — usado pelo card do aparelho na ficha do cliente, em
  /// que o usuário clicou em "Nova OS" para aquele equipamento específico.
  final bool startAtOrderStep;

  const NewServiceOrderPage({
    super.key,
    this.customerId,
    this.customerDeviceId,
    this.originOrderId,
    this.startAtOrderStep = false,
  });

  /// Lê o `customerId` da query da rota `/service-orders/new` (D-17).
  static int? customerIdFrom(Uri uri) => _intFromQuery(uri, 'customerId');

  /// Lê o `customerDeviceId` da query (A13).
  static int? customerDeviceIdFrom(Uri uri) =>
      _intFromQuery(uri, 'customerDeviceId');

  /// Lê o `originOrderId` da query (A13).
  static int? originOrderIdFrom(Uri uri) => _intFromQuery(uri, 'originOrderId');

  /// Lê o `startAtOrderStep` da query; ausente equivale a `false`.
  static bool startAtOrderStepFrom(Uri uri) =>
      uri.queryParameters['startAtOrderStep'] == 'true';

  static int? _intFromQuery(Uri uri, String name) =>
      int.tryParse(uri.queryParameters[name] ?? '');

  @override
  State<NewServiceOrderPage> createState() => _NewServiceOrderPageState();
}

class _NewServiceOrderPageState extends State<NewServiceOrderPage>
    with RefreshOnReturn<NewServiceOrderPage> {
  late final NewServiceOrderController _controller;

  int _currentStep = 1;
  bool _isQuickCustomerRegister = false;
  NewOrderDevice? _selectedExistingDevice;
  String? _highlightedApCode;
  NewDeviceDraft? _newDeviceDraft;
  bool _showNewDeviceForm = false;
  String _query = '';

  /// OS entregue que originou esta abertura, carregada quando `originOrderId`
  /// vem da rota (A13). Fica `null` quando não há sugestão de revisão.
  NewOrderLastOrder? _originOrder;

  @override
  void initState() {
    super.initState();
    _controller = NewServiceOrderController(
      serviceOrderRepository: context.read<ServiceOrderRepository>(),
      customerDeviceRepository: context.read<CustomerDeviceRepository>(),
      catalogRepository: context.read<CatalogRepository>(),
      customerRepository: context.read<CustomerRepository>(),
      whatsAppSessionRepository: context.read<WhatsAppSessionRepository>(),
    );
    unawaited(_controller.loadCatalog());
    unawaited(_controller.loadNotificationSettings());
    unawaited(_controller.loadStatistics());
    final customerId = widget.customerId;
    if (customerId != null) unawaited(_openWithCustomer(customerId));
  }

  /// Carrega o cliente recebido pela rota e abre o Passo 2 com os aparelhos
  /// dele (D-17). Quando a rota também traz `customerDeviceId`, pré-seleciona
  /// esse aparelho físico; com `originOrderId` (A13), carrega a OS entregue de
  /// origem para o Passo 3 já sugerir a revisão. Em falha, permanece no Passo 1
  /// normal com aviso.
  Future<void> _openWithCustomer(int customerId) async {
    final item = await _controller.loadCustomer(customerId);
    if (!mounted || item == null) return;

    final deviceId = widget.customerDeviceId;
    final summary = deviceId == null
        ? null
        : _controller.customerDevices
              .where((d) => d.id == deviceId)
              .firstOrNull;
    final device = summary == null ? null : newOrderDeviceFrom(summary);
    final canSelectDevice = device != null && !device.isBlockedForNewOrder;

    NewOrderLastOrder? originOrder;
    if (canSelectDevice && widget.originOrderId != null) {
      final loaded = await _controller.loadOriginOrder(widget.originOrderId!);
      if (!mounted) return;
      originOrder = loaded == null ? null : newOrderLastOrderFrom(loaded);
    }
    if (!mounted) return;

    if (canSelectDevice) _controller.selectExistingDevice(summary!);

    setState(() {
      _isQuickCustomerRegister = false;
      _resetDeviceState();
      // Com o aparelho já definido pelo chamador (card da ficha do cliente),
      // não há o que escolher: cai direto no formulário da OS.
      _currentStep = canSelectDevice && widget.startAtOrderStep ? 3 : 2;
      if (device != null) {
        _highlightedApCode = device.apCode;
        _selectedExistingDevice = canSelectDevice ? device : null;
      }
      _originOrder = originOrder;
    });

    if (deviceId != null && device == null) {
      SnackBarUtil().hideCurrent();
      SnackBarUtil().showWarning(
        'O aparelho selecionado não está mais disponível para este cliente.',
      );
    } else if (device != null && !canSelectDevice) {
      _warnBlockedDevice(device);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Relê template de confirmação, conexão do WhatsApp e indicadores ao voltar
  /// de outra rota (ex.: Configurações → Mensagens), sem tocar no formulário
  /// já preenchido nem no cliente/aparelho selecionado.
  @override
  Future<void> refreshOnReturn() async {
    await Future.wait([
      _controller.loadNotificationSettings(),
      _controller.loadStatistics(),
    ]);
  }

  NewOrderCustomer? get _customer {
    final item = _controller.selectedCustomer;
    return item == null ? null : newOrderCustomerFrom(item);
  }

  List<NewOrderDevice> get _devices =>
      _controller.customerDevices.map(newOrderDeviceFrom).toList();

  /// A origem da revisão só vale enquanto o aparelho selecionado for o que a
  /// rota indicou; se o usuário trocar de aparelho, a sugestão deixa de valer.
  bool get _isRouteDeviceSelected =>
      widget.customerDeviceId == null ||
      _selectedExistingDevice?.customerDeviceId == widget.customerDeviceId;

  void _handleQueryChanged(String value) {
    _query = value.trim();
    if (_query.isEmpty) return;
    unawaited(_controller.lookup(_query));
  }

  List<NewOrderLookupMatch> _matches() {
    if (_query.isEmpty) return const [];
    return _controller.lookupResults
        .map(
          (item) => NewOrderLookupMatch(customer: newOrderCustomerFrom(item)),
        )
        .toList();
  }

  void _resetDeviceState() {
    _selectedExistingDevice = null;
    _highlightedApCode = null;
    _newDeviceDraft = null;
    _showNewDeviceForm = false;
    _originOrder = null;
  }

  /// Mantém o comportamento do Passo 2 para aparelho bloqueado (decisão 3):
  /// destaca o card e avisa, sem selecionar para a nova OS.
  void _warnBlockedDevice(NewOrderDevice device) {
    SnackBarUtil().hideCurrent();
    SnackBarUtil().showWarning(
      device.hasOpenOrder
          ? '${device.apCode} já possui a OS #${device.openOrderId ?? ''} em aberto. Abra a OS existente ou use "Clonar Aparelho".'
          : '${device.apCode} foi descartado e não pode receber nova OS. Use "Clonar Aparelho" se for outro equipamento igual.',
    );
  }

  Future<void> _handleSelectCustomer(
    NewOrderCustomer customer, {
    NewOrderDevice? matchedDevice,
  }) async {
    final item = _controller.lookupResults
        .where((i) => i.customerId == customer.id)
        .firstOrNull;
    if (item == null) return;
    setState(() {
      _isQuickCustomerRegister = false;
      _resetDeviceState();
      _currentStep = 2;
    });
    await _controller.selectCustomer(item);
    if (!mounted) return;
    final matchedId = item.matchedCustomerDeviceId;
    if (matchedId == null) return;
    final matched = _devices
        .where((d) => d.customerDeviceId == matchedId)
        .firstOrNull;
    if (matched == null) return;
    setState(() {
      _highlightedApCode = matched.apCode;
      if (!matched.isBlockedForNewOrder) _selectedExistingDevice = matched;
    });
    if (matched.isBlockedForNewOrder) {
      _warnBlockedDevice(matched);
    }
  }

  Future<void> _handleCreateQuickCustomer(NewOrderCustomer customer) async {
    final created = await _controller.createQuickCustomer(
      name: customer.name,
      phone: customer.phone,
      cpf: BrFormat.normalizeDocument(customer.document ?? ''),
      gender: customer.gender,
      notes: customer.notes,
      secondaryPhones: customer.secondaryPhones,
    );
    if (created == null || !mounted) return;
    setState(() {
      _isQuickCustomerRegister = false;
      _resetDeviceState();
      _showNewDeviceForm = true;
      _currentStep = 2;
    });
  }

  void _handleSelectExistingDevice(NewOrderDevice device) {
    if (device.isBlockedForNewOrder) return;
    final summary = _controller.customerDevices
        .where((d) => d.id == device.customerDeviceId)
        .firstOrNull;
    if (summary == null) return;
    _controller.selectExistingDevice(summary);
    setState(() {
      _selectedExistingDevice = device;
      _newDeviceDraft = null;
      _showNewDeviceForm = false;
      _currentStep = 3;
    });
  }

  void _handleOpenExistingOrder(int orderId) {
    unawaited(WsNavigator.pushServiceOrderDetails(context, orderId));
  }

  void _handleCloneDevice(NewOrderDevice source) {
    setState(() {
      _selectedExistingDevice = null;
      _newDeviceDraft = NewDeviceDraft(
        typeId: source.typeId,
        brandId: source.brandId,
        modelId: source.modelId,
        type: source.type,
        brand: source.brand,
        model: source.model,
        colors: List<String>.from(source.colors),
        clonedFromExisting: true,
        sourceApCode: source.apCode,
      );
      _showNewDeviceForm = true;
    });
    SnackBarUtil().hideCurrent();
    SnackBarUtil().showWarning(
      'Atenção: "Clonar Aparelho" cadastra um NOVO aparelho físico '
      '(além da OS), e não apenas uma nova OS em ${source.apCode}.',
    );
  }

  void _handleOpenBlankNewDevice() {
    setState(() {
      _selectedExistingDevice = null;
      _newDeviceDraft = NewDeviceDraft();
      _showNewDeviceForm = true;
    });
  }

  void _handleConfirmNewDevice(NewDeviceDraft draft) {
    _controller.startNewDevice();
    setState(() {
      _selectedExistingDevice = null;
      _newDeviceDraft = draft;
      _showNewDeviceForm = false;
      _currentStep = 3;
    });
  }

  void _resetAll() {
    setState(() {
      _currentStep = 1;
      _isQuickCustomerRegister = false;
      _resetDeviceState();
    });
  }

  String? _blankToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _handleSubmitOrder(OrderSubmissionPayload payload) async {
    final customer = _customer;
    if (customer == null) return;
    _controller.setAccessories(payload.accessories);
    final existing = _selectedExistingDevice;
    final draft = _newDeviceDraft;

    final ServiceOrder? created;
    if (existing != null) {
      created = await _controller.submitForExistingDevice(
        customerDeviceId: existing.customerDeviceId,
        problem: payload.problem,
        observation: _blankToNull(payload.notes),
        budgetFee: payload.inspectionFee,
        urgency: payload.hasUrgency,
        revision: payload.isRevision,
        originOrderId: payload.isRevision
            ? int.tryParse(payload.originOrderId ?? '')
            : null,
        warrantyDays: payload.warrantyDays,
      );
    } else if (draft != null) {
      created = await _controller.submitForNewDevice(
        customerId: customer.id,
        typeBrandModel: TypeBrandModelInput(
          type: draft.type,
          brand: draft.brand,
          model: draft.model,
        ),
        colors: draft.colors,
        label: _blankToNull(draft.label),
        serialNumber: _blankToNull(draft.serialNumber),
        physicalNotes: _blankToNull(draft.physicalNotes),
        problem: payload.problem,
        observation: _blankToNull(payload.notes),
        budgetFee: payload.inspectionFee,
        urgency: payload.hasUrgency,
        warrantyDays: payload.warrantyDays,
      );
    } else {
      return;
    }
    if (created == null || !mounted) return;
    final order = created;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _OrderCreatedSummaryDialog(
        order: order,
        customer: customer,
        existingDevice: existing,
        newDeviceDraft: draft,
        payload: payload,
        onNewOrder: () {
          Navigator.of(dialogContext).pop();
          _resetAll();
        },
        onOpenOrder: () {
          Navigator.of(dialogContext).pop();
          // Substitui a rota: voltar da OS criada não deve reabrir o
          // formulário preenchido.
          unawaited(
            WsNavigator.pushServiceOrderDetails(
              context,
              order.id,
              replaced: true,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<NewServiceOrderController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          child: Consumer<NewServiceOrderController>(
            builder: (context, controller, _) {
              final customer = _customer;
              final canAccessStep2 = customer != null;
              final canAccessStep3 =
                  customer != null &&
                  (_selectedExistingDevice != null || _newDeviceDraft != null);
              final catalog = NewOrderCatalog(
                deviceTypes: controller.deviceTypes,
                deviceBrands: controller.deviceBrands,
                colors: controller.colors,
                accessories: controller.accessoryResults
                    .map((a) => a.name)
                    .toList(),
                suggestionsFor: (_) =>
                    controller.accessorySuggestions.map((a) => a.name).toList(),
              );

              return Provider<NewOrderCatalog>.value(
                value: catalog,
                updateShouldNotify: (_, _) => true,
                child: SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: WsSpacing.pageMaxWidth,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 16,
                          children: [
                            const WsPageHeader(
                              title: 'Nova Ordem de Serviço',
                              subtitle:
                                  'Busque o cliente, aparelho ou OS anterior, selecione o equipamento e registre a entrada.',
                            ),
                            StepIndicatorBar(
                              currentStep: _currentStep,
                              canAccessStep2: canAccessStep2,
                              canAccessStep3: canAccessStep3,
                              onStepTap: (step) =>
                                  setState(() => _currentStep = step),
                            ),
                            if (_currentStep == 1)
                              CustomerStepSection(
                                matches: _matches(),
                                onQueryChanged: _handleQueryChanged,
                                selectedCustomer: customer,
                                isQuickRegister: _isQuickCustomerRegister,
                                onSelectCustomer: _handleSelectCustomer,
                                onToggleQuickRegister: (value) => setState(
                                  () => _isQuickCustomerRegister = value,
                                ),
                                onCreateQuickCustomer:
                                    _handleCreateQuickCustomer,
                              )
                            else if (_currentStep == 2 && customer != null)
                              Semantics(
                                identifier: 'newOrder.deviceStep',
                                container: true,
                                child: DeviceStepSection(
                                  customer: customer,
                                  customerDevices: _devices,
                                  selectedDevice: _selectedExistingDevice,
                                  highlightedApCode: _highlightedApCode,
                                  newDeviceDraft: _newDeviceDraft,
                                  showNewDeviceForm: _showNewDeviceForm,
                                  operationalAlerts:
                                      controller.operationalAlerts,
                                  onSelectExistingDevice:
                                      _handleSelectExistingDevice,
                                  onOpenExistingOrder: _handleOpenExistingOrder,
                                  onCloneDevice: _handleCloneDevice,
                                  onOpenBlankNewDevice:
                                      _handleOpenBlankNewDevice,
                                  onCancelNewDevice: () => setState(
                                    () => _showNewDeviceForm = false,
                                  ),
                                  onConfirmNewDevice: _handleConfirmNewDevice,
                                  onBackToCustomer: () =>
                                      setState(() => _currentStep = 1),
                                ),
                              )
                            else if (_currentStep == 3 && customer != null)
                              OrderStepSection(
                                customer: customer,
                                selectedDevice: _selectedExistingDevice,
                                newDeviceDraft: _newDeviceDraft,
                                operationalAlerts: controller.operationalAlerts,
                                originOrderId: _isRouteDeviceSelected
                                    ? widget.originOrderId
                                    : null,
                                originOrder: _isRouteDeviceSelected
                                    ? _originOrder
                                    : null,
                                onChangeDeviceOrCustomer: () =>
                                    setState(() => _currentStep = 2),
                                onSubmitOrder: (payload) =>
                                    unawaited(_handleSubmitOrder(payload)),
                                notificationSection: NotifyCustomerControls(
                                  semanticsPrefix: 'newOrder',
                                  title:
                                      'Enviar confirmação por WhatsApp ao cliente',
                                  notify: controller.notifyCustomer,
                                  onNotifyChanged: controller.setNotifyCustomer,
                                  phones: controller.notifyPhones,
                                  selectedPhoneId: controller.notifyPhoneId,
                                  onPhoneChanged: controller.setNotifyPhone,
                                  blockedReasons:
                                      controller.notifyBlockedReasons,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _OrderCreatedSummaryDialog extends StatelessWidget {
  final ServiceOrder order;
  final NewOrderCustomer customer;
  final NewOrderDevice? existingDevice;
  final NewDeviceDraft? newDeviceDraft;
  final OrderSubmissionPayload payload;
  final VoidCallback onNewOrder;
  final VoidCallback onOpenOrder;

  const _OrderCreatedSummaryDialog({
    required this.order,
    required this.customer,
    required this.existingDevice,
    required this.newDeviceDraft,
    required this.payload,
    required this.onNewOrder,
    required this.onOpenOrder,
  });

  @override
  Widget build(BuildContext context) {
    final device = existingDevice;
    final draft = newDeviceDraft;
    final deviceLabel = device != null
        ? '${device.apCode} — ${device.typeBrandModel}${device.label.isEmpty ? '' : ' (${device.label})'}'
        : 'NOVO APARELHO — ${draft?.type ?? ''} ${draft?.brand ?? ''} ${draft?.model ?? ''}';

    return WsDialog(
      title: 'OS aberta com sucesso!',
      subtitle: order.code,
      icon: Icons.check_circle_outline,
      tone: WsDialogTone.success,
      size: WsDialogSize.md,
      semanticsPrefix: 'newOrder.dialog',
      body: WsDialogSummaryList(
        semanticsIdentifier: 'newOrder.dialogSummary',
        items: [
          WsDialogSummaryItem(label: 'Cliente', value: customer.name),
          WsDialogSummaryItem(label: 'Aparelho', value: deviceLabel),
          WsDialogSummaryItem(label: 'Defeito', value: payload.problem),
          WsDialogSummaryItem(
            label: 'Acessórios',
            value: payload.accessories.isEmpty
                ? 'Nenhum'
                : payload.accessories.join(', '),
          ),
          WsDialogSummaryItem(
            label: 'Garantia',
            value: '${payload.warrantyDays} dias',
          ),
          WsDialogSummaryItem(
            label: 'Urgência',
            value: payload.hasUrgency ? 'Sim' : 'Não',
          ),
          WsDialogSummaryItem(
            label: 'Revisão',
            value: payload.isRevision
                ? 'Sim (OS origem #${payload.originOrderId ?? '-'})'
                : 'Não',
          ),
          WsDialogSummaryItem(
            label: 'Taxa de orçamento',
            value: payload.inspectionFee?.toBrCurrency ?? 'R\$ 0,00',
          ),
          if (payload.notes.isNotEmpty)
            WsDialogSummaryItem(label: 'Obs.', value: payload.notes),
        ],
      ),
      secondaryAction: WsDialogAction(
        label: 'Abrir OS',
        semanticsIdentifier: 'newOrder.dialogOpenOrder',
        onPressed: onOpenOrder,
      ),
      primaryAction: WsDialogAction(
        label: 'Nova OS',
        semanticsIdentifier: 'newOrder.dialogResetOrder',
        onPressed: onNewOrder,
      ),
      onClose: onOpenOrder,
    );
  }
}
