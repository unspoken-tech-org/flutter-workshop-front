import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_flow.dart';
import 'package:flutter_workshop_front/models/types_brands_models/type_brand_model_input.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_form_guard.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/customer_step_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/device_step_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/new_order_sheets.dart';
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
    with RefreshOnReturn<NewServiceOrderPage>, WidgetsBindingObserver {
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

  /// Guarda o que está digitado no passo visível (ver [NewOrderFormGuard]).
  final NewOrderFormGuard _formGuard = NewOrderFormGuard();
  final GlobalKey _customerSearchKey = GlobalKey();

  /// Mantém o estado do passo 2 (rascunho e leitura de etiqueta em andamento)
  /// quando a largura cruza o breakpoint de 800dp, ex.: girar o celular com a
  /// câmera aberta (WORKS-168).
  final GlobalKey _deviceStepKey = GlobalKey();

  /// Passo em que a página abriu: voltar nele sai da Nova OS (ex.: ficha do
  /// cliente, que abre no passo 2 ou 3).
  int _openedStep = 1;

  /// Aparelho novo já confirmado no passo 2. Passar do 3 ao 2 não o perde, mas
  /// sair da página pede confirmação.
  bool _newDeviceConfirmed = false;
  bool _searchFocused = false;
  bool _confirmingDiscard = false;

  /// Trocar esta chave recria o cadastro rápido vazio (depois de "Descartar").
  int _customerFormResetCount = 0;

  /// Leitura de etiqueta (só Android ou câmera fake de E2E); `null` esconde.
  LabelScanFlow? _labelScanFlow;

  /// `labelScanId` de um `SERIAL` confirmado, enviado com `customerDeviceId`.
  String? _existingLabelScanId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = NewServiceOrderController(
      serviceOrderRepository: context.read<ServiceOrderRepository>(),
      customerDeviceRepository: context.read<CustomerDeviceRepository>(),
      catalogRepository: context.read<CatalogRepository>(),
      customerRepository: context.read<CustomerRepository>(),
      whatsAppSessionRepository: context.read<WhatsAppSessionRepository>(),
    );
    final labelScan = context.read<LabelScanSetup?>();
    if (labelScan != null && labelScan.buttonVisible) {
      _labelScanFlow = LabelScanFlow(labelScan);
    }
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
    // Se o usuário escolheu outro cliente enquanto isso, nada deste cliente vale.
    if (!mounted ||
        _controller.selectedCustomer?.customerId != item.customerId) {
      return;
    }

    if (canSelectDevice) _controller.selectExistingDevice(summary!);

    setState(() {
      _isQuickCustomerRegister = false;
      _resetDeviceState();
      // Com o aparelho já definido pelo chamador (card da ficha do cliente),
      // não há o que escolher: cai direto no formulário da OS.
      _currentStep = canSelectDevice && widget.startAtOrderStep ? 3 : 2;
      _openedStep = _currentStep;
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
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    // Teclado abrindo ou fechando muda a área visível: a busca tem que continuar
    // no topo dela. Só age com a busca focada.
    _scheduleSearchVisible();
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
    unawaited(_lookupAndKeepSearchVisible(_query));
  }

  Future<void> _lookupAndKeepSearchVisible(String query) async {
    await _controller.lookup(query);
    if (mounted) _scheduleSearchVisible();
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
    _existingLabelScanId = null;
    _selectedExistingDevice = null;
    _highlightedApCode = null;
    _newDeviceDraft = null;
    _showNewDeviceForm = false;
    _originOrder = null;
    _newDeviceConfirmed = false;
  }

  /// Mantém o comportamento do Passo 2 para aparelho bloqueado (decisão 3):
  /// destaca o card e avisa, sem selecionar para a nova OS.
  void _warnBlockedDevice(NewOrderDevice device) {
    final openOrderId = device.openOrderId;
    final openOrderLabel = openOrderId == null
        ? 'uma OS'
        : 'a ${newOrderOrderCode(openOrderId)}';
    SnackBarUtil().hideCurrent();
    SnackBarUtil().showWarning(
      device.hasOpenOrder
          ? '${device.apCode} já possui $openOrderLabel em aberto. Abra a OS existente ou use "Clonar Aparelho".'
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
    final applied = await _controller.selectCustomer(item);
    if (!mounted || !applied) return;
    // A lista pode chegar depois de o usuário já ter começado outro aparelho:
    // a sugestão da busca não passa por cima da escolha dele.
    if (_showNewDeviceForm ||
        _newDeviceConfirmed ||
        _selectedExistingDevice != null) {
      return;
    }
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
    // Se o usuário escolheu outro cliente durante o cadastro, o passo do
    // cliente recém-criado não é aplicado.
    if (created == null ||
        !mounted ||
        _controller.selectedCustomer?.customerId != created.customerId) {
      return;
    }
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
      _existingLabelScanId = null;
      _selectedExistingDevice = device;
      _newDeviceConfirmed = false;
      _newDeviceDraft = null;
      _showNewDeviceForm = false;
      _currentStep = 3;
    });
  }

  /// Fluxo "Escanear etiqueta". Trata aqui os desfechos de aparelho
  /// existente; o formulário trata preenchimento/descarte.
  Future<LabelScanOutcome?> _handleScanLabel() async {
    final flow = _labelScanFlow;
    final customer = _controller.selectedCustomer;
    if (flow == null || customer == null) return null;
    final outcome = await flow.run(
      context,
      customerId: customer.customerId,
      attach: (candidate, result) => _controller.attachScanToExistingDevice(
        customerDeviceId: candidate.id,
        serialNumber:
            result.suggestion.serialNumber ??
            result.extracted.serialNumber.text,
        scannedVoltage:
            result.suggestion.voltage ??
            DeviceVoltage.fromApiValue(result.extracted.voltage.text),
        candidateVoltage: candidate.voltage,
        labelScanId: result.scanId,
      ),
    );
    if (!mounted ||
        _controller.selectedCustomer?.customerId != customer.customerId) {
      return null;
    }
    switch (outcome) {
      case LabelScanUseExisting(:final customerDeviceId, :final labelScanId):
        final device = _devices
            .where((d) => d.customerDeviceId == customerDeviceId)
            .firstOrNull;
        if (device == null || device.isBlockedForNewOrder) return null;
        _handleSelectExistingDevice(device);
        setState(() => _existingLabelScanId = labelScanId);
      case LabelScanPatchedExisting(:final customerDeviceId):
        // O PATCH consumiu a leitura: a OS não reenvia o `labelScanId`.
        final device = _devices
            .where((d) => d.customerDeviceId == customerDeviceId)
            .firstOrNull;
        if (device != null) _handleSelectExistingDevice(device);
      default:
        break;
    }
    return outcome;
  }

  void _handleOpenExistingOrder(int orderId) {
    unawaited(WsNavigator.pushServiceOrderDetails(context, orderId));
  }

  void _handleCloneDevice(NewOrderDevice source) {
    setState(() {
      _newDeviceConfirmed = false;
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
      _newDeviceConfirmed = false;
      _selectedExistingDevice = null;
      _newDeviceDraft = NewDeviceDraft();
      _showNewDeviceForm = true;
    });
  }

  void _handleConfirmNewDevice(NewDeviceDraft draft) {
    _controller.startNewDevice();
    setState(() {
      _newDeviceConfirmed = true;
      _selectedExistingDevice = null;
      _newDeviceDraft = draft;
      _showNewDeviceForm = false;
      _currentStep = 3;
    });
  }

  void _resetAll() {
    setState(() {
      _currentStep = 1;
      _openedStep = 1;
      _isQuickCustomerRegister = false;
      _customerFormResetCount++;
      _query = '';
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
        labelScanId: _existingLabelScanId,
        onLabelScanAlreadyUsed: () {
          if (mounted) setState(() => _existingLabelScanId = null);
        },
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
        voltage: draft.voltage,
        problem: payload.problem,
        observation: _blankToNull(payload.notes),
        budgetFee: payload.inspectionFee,
        urgency: payload.hasUrgency,
        warrantyDays: payload.warrantyDays,
        labelScanId: draft.labelScanId,
        onLabelScanAlreadyUsed: () => draft.labelScanId = null,
      );
    } else {
      return;
    }
    if (created == null || !mounted) return;
    final order = created;
    final summaryItems = _buildOrderSummaryItems(
      customer: customer,
      existingDevice: existing,
      newDeviceDraft: draft,
      payload: payload,
    );

    if (MediaQuery.sizeOf(context).width < 800) {
      final action = await showNewOrderCreatedSheet(
        context,
        orderCode: order.code,
        items: summaryItems,
      );
      if (!mounted) return;
      if (action == NewOrderCreatedSheetAction.newOrder) {
        _resetAll();
      } else {
        // Voltar, tocar fora ou arrastar abre a OS, como no diálogo do desktop.
        unawaited(
          WsNavigator.pushServiceOrderDetails(
            context,
            order.id,
            replaced: true,
          ),
        );
      }
      return;
    }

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

  void _handleSearchFocusChanged(bool focused) {
    setState(() => _searchFocused = focused);
    if (focused) _scheduleSearchVisible();
  }

  bool get _keyboardOpen =>
      mounted && MediaQuery.viewInsetsOf(context).bottom > 0;

  /// Rola até a busca no próximo frame, só com teclado aberto e busca focada.
  /// Não roda em reconstrução: o usuário precisa poder rolar a lista.
  void _scheduleSearchVisible() {
    if (!_searchFocused) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_searchFocused || !_keyboardOpen) return;
      final searchContext = _customerSearchKey.currentContext;
      if (searchContext == null) return;
      unawaited(Scrollable.ensureVisible(searchContext, alignment: 0));
    });
  }

  void _handlePopInvoked(bool didPop, Object? result) {
    if (didPop) return;
    unawaited(_handleBack());
  }

  /// Ordem: formulário aberto primeiro, depois o passo em que a página abriu
  /// (sai da Nova OS), depois a sequência 3 → 2 → 1 → sai.
  Future<void> _handleBack() async {
    if (_currentStep == 1 && _isQuickCustomerRegister) {
      return _leaveCurrentForm(
        () => setState(() => _isQuickCustomerRegister = false),
      );
    }
    if (_currentStep == 2 && _showNewDeviceForm) {
      return _leaveCurrentForm(_closeNewDeviceForm);
    }
    if (_currentStep == _openedStep) {
      return _leaveCurrentForm(_exitPage, leavingPage: true);
    }
    switch (_currentStep) {
      case 3:
        return _leaveCurrentForm(() => setState(() => _currentStep = 2));
      case 2:
        return _leaveCurrentForm(() => setState(() => _currentStep = 1));
      default:
        return _leaveCurrentForm(_exitPage, leavingPage: true);
    }
  }

  void _handleStepTap(int step) {
    if (step == _currentStep) return;
    unawaited(_leaveCurrentForm(() => _goToStep(step)));
  }

  /// Vai ao passo tocado. Depois de um descarte, o passo 3 pode ter deixado de
  /// valer (sem aparelho): nesse caso a página fica na lista do passo 2.
  void _goToStep(int step) {
    final valid = step != 3 || _canAccessStep3;
    setState(() => _currentStep = valid ? step : 2);
  }

  /// Passo 3 só com cliente e aparelho definido (existente ou novo confirmado),
  /// e sem o formulário de aparelho novo aberto. Rascunho em branco ou clone
  /// ainda não confirmado não liberam o passo.
  bool get _canAccessStep3 =>
      _customer != null &&
      !_showNewDeviceForm &&
      (_selectedExistingDevice != null || _newDeviceConfirmed);

  /// Caminho único para voltar, trocar de passo e sair. Sem nada a perder,
  /// executa [go]; senão pede confirmação e executa só com "Descartar". Com
  /// envio em andamento, é ignorado.
  Future<void> _leaveCurrentForm(
    VoidCallback go, {
    bool leavingPage = false,
  }) async {
    if (_controller.submitCommand.running || _confirmingDiscard) return;
    final hasInput =
        _formGuard.hasInput || (leavingPage && _newDeviceConfirmed);
    if (!hasInput) {
      go();
      return;
    }
    _confirmingDiscard = true;
    final bool? discard;
    try {
      discard = await _showDiscardDialog(leavingPage: leavingPage);
    } finally {
      _confirmingDiscard = false;
    }
    if (!mounted || discard != true) return;
    setState(_discardCurrentStepInput);
    go();
  }

  void _discardCurrentStepInput() {
    switch (_currentStep) {
      case 1:
        _customerFormResetCount++;
        _query = '';
      case 2:
        _resetDeviceState();
    }
  }

  void _closeNewDeviceForm() {
    setState(() {
      _showNewDeviceForm = false;
      _newDeviceDraft = null;
    });
  }

  void _exitPage() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    unawaited(WsNavigator.pushServiceOrdersList(context));
  }

  Future<bool?> _showDiscardDialog({required bool leavingPage}) {
    if (MediaQuery.sizeOf(context).width < 800) {
      return showNewOrderDiscardSheet(context, leavingPage: leavingPage);
    }
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => WsDialog(
        title: 'Descartar o que foi preenchido?',
        icon: Icons.warning_amber_rounded,
        tone: WsDialogTone.warning,
        size: WsDialogSize.sm,
        semanticsPrefix: 'newOrder.discardDialog',
        body: Text(
          leavingPage
              ? 'Os dados digitados serão perdidos.'
              : 'Os dados digitados neste passo serão perdidos.',
        ),
        secondaryAction: WsDialogAction(
          label: 'Continuar editando',
          semanticsIdentifier: 'newOrder.discardDialog.keep',
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        primaryAction: WsDialogAction(
          label: 'Descartar',
          semanticsIdentifier: 'newOrder.discardDialog.discard',
          destructive: true,
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
        onClose: () => Navigator.of(dialogContext).pop(false),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // No passo 1, com o teclado aberto e a busca focada, a página ganha 260 px
    // no fim para a busca subir ao topo com resultados visíveis. Nos passos 2 e
    // 3 a marca de foco pode ter ficado ligada: não reserva espaço ali.
    final keyboardSpace =
        _currentStep == 1 &&
            !_isQuickCustomerRegister &&
            _searchFocused &&
            MediaQuery.viewInsetsOf(context).bottom > 0
        ? 260.0
        : 0.0;
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 800;
    final horizontalPadding = width < 640
        ? 16.0
        : width < 1024
        ? 24.0
        : 32.0;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: _handlePopInvoked,
      child: ChangeNotifierProvider.value(
        value: _controller,
        child: ProviderUiMessageListener<NewServiceOrderController>(
          child: WsScaffold(
            backgroundColor: WsColors.surfaceSubtle,
            child: Consumer<NewServiceOrderController>(
              builder: (context, controller, _) {
                final customer = _customer;
                final canAccessStep2 = customer != null;
                final canAccessStep3 = _canAccessStep3;
                final catalog = NewOrderCatalog(
                  deviceTypes: controller.deviceTypes,
                  deviceBrands: controller.deviceBrands,
                  colors: controller.colors,
                  accessories: controller.accessoryResults
                      .map((a) => a.name)
                      .toList(),
                  suggestionsFor: (_) => controller.accessorySuggestions
                      .map((a) => a.name)
                      .toList(),
                );

                return Provider<NewOrderCatalog>.value(
                  value: catalog,
                  updateShouldNotify: (_, _) => true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!isMobile)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPadding,
                            vertical: 16,
                          ),
                          decoration: const BoxDecoration(
                            color: WsColors.surface,
                            border: Border(
                              bottom: BorderSide(color: WsColors.border),
                            ),
                          ),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1024),
                              child: const WsPageHeader(
                                title: 'Nova Ordem de Serviço',
                                subtitle:
                                    'Busque o cliente, aparelho ou OS anterior, selecione o equipamento e registre a entrada.',
                              ),
                            ),
                          ),
                        )
                      else
                        StepIndicatorBar(
                          currentStep: _currentStep,
                          canAccessStep2: canAccessStep2,
                          canAccessStep3: canAccessStep3,
                          onStepTap: _handleStepTap,
                        ),
                      Expanded(
                        child: KeyboardRevealScrollView(
                          // Cada passo abre no topo, sem herdar a rolagem do anterior.
                          key: ValueKey('newOrder.scroll.$_currentStep'),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1024),
                              child: Padding(
                                padding: isMobile
                                    ? const EdgeInsets.fromLTRB(16, 16, 16, 24)
                                    : EdgeInsets.fromLTRB(
                                        horizontalPadding,
                                        24,
                                        horizontalPadding,
                                        24,
                                      ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: isMobile ? 16 : 20,
                                  children: [
                                    if (!isMobile)
                                      StepIndicatorBar(
                                        currentStep: _currentStep,
                                        canAccessStep2: canAccessStep2,
                                        canAccessStep3: canAccessStep3,
                                        onStepTap: _handleStepTap,
                                      ),
                                    if (_currentStep == 1)
                                      CustomerStepSection(
                                        key: ValueKey(
                                          'newOrder.customerStep.$_customerFormResetCount',
                                        ),
                                        matches: _matches(),
                                        onQueryChanged: _handleQueryChanged,
                                        selectedCustomer: customer,
                                        isQuickRegister:
                                            _isQuickCustomerRegister,
                                        onSelectCustomer: _handleSelectCustomer,
                                        onToggleQuickRegister: (value) =>
                                            setState(() {
                                              _isQuickCustomerRegister = value;
                                              _searchFocused = false;
                                            }),
                                        onCreateQuickCustomer:
                                            _handleCreateQuickCustomer,
                                        formGuard: _formGuard,
                                        searchKey: _customerSearchKey,
                                        onSearchFocusChanged:
                                            _handleSearchFocusChanged,
                                      )
                                    else if (_currentStep == 2 &&
                                        customer != null)
                                      Semantics(
                                        identifier: 'newOrder.deviceStep',
                                        container: true,
                                        child: DeviceStepSection(
                                          key: _deviceStepKey,
                                          customer: customer,
                                          customerDevices: _devices,
                                          selectedDevice:
                                              _selectedExistingDevice,
                                          highlightedApCode: _highlightedApCode,
                                          newDeviceDraft: _newDeviceDraft,
                                          showNewDeviceForm: _showNewDeviceForm,
                                          operationalAlerts:
                                              controller.operationalAlerts,
                                          onSelectExistingDevice:
                                              _handleSelectExistingDevice,
                                          onOpenExistingOrder:
                                              _handleOpenExistingOrder,
                                          onCloneDevice: _handleCloneDevice,
                                          onOpenBlankNewDevice:
                                              _handleOpenBlankNewDevice,
                                          onCancelNewDevice: () => setState(
                                            () => _showNewDeviceForm = false,
                                          ),
                                          onConfirmNewDevice:
                                              _handleConfirmNewDevice,
                                          onScanLabel: _labelScanFlow == null
                                              ? null
                                              : _handleScanLabel,
                                          onBackToCustomer: () => unawaited(
                                            _leaveCurrentForm(
                                              () => setState(
                                                () => _currentStep = 1,
                                              ),
                                            ),
                                          ),
                                          formGuard: _formGuard,
                                        ),
                                      )
                                    else if (_currentStep == 3 &&
                                        customer != null)
                                      OrderStepSection(
                                        customer: customer,
                                        selectedDevice: _selectedExistingDevice,
                                        newDeviceDraft: _newDeviceDraft,
                                        operationalAlerts:
                                            controller.operationalAlerts,
                                        originOrderId: _isRouteDeviceSelected
                                            ? widget.originOrderId
                                            : null,
                                        originOrder: _isRouteDeviceSelected
                                            ? _originOrder
                                            : null,
                                        onChangeDeviceOrCustomer: () =>
                                            unawaited(
                                              _leaveCurrentForm(
                                                () => setState(
                                                  () => _currentStep = 2,
                                                ),
                                              ),
                                            ),
                                        formGuard: _formGuard,
                                        onSubmitOrder: (payload) => unawaited(
                                          _handleSubmitOrder(payload),
                                        ),
                                        notificationSection:
                                            WhatsAppNotificationSection(
                                              title:
                                                  'Enviar confirmação por WhatsApp ao cliente',
                                              notify: controller.notifyCustomer,
                                              onNotifyChanged:
                                                  controller.setNotifyCustomer,
                                              phones: controller.notifyPhones,
                                              selectedPhoneId:
                                                  controller.notifyPhoneId,
                                              onPhoneChanged:
                                                  controller.setNotifyPhone,
                                              blockedReasons: controller
                                                  .notifyBlockedReasons,
                                            ),
                                      ),
                                    if (keyboardSpace > 0)
                                      SizedBox(height: keyboardSpace),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

String _orderCreatedDeviceLabel(NewOrderDevice? device, NewDeviceDraft? draft) {
  if (device != null) {
    return '${device.apCode} — ${device.typeBrandModel}${device.label.isEmpty ? '' : ' (${device.label})'}';
  }
  final draftName = [
    draft?.type ?? '',
    draft?.brand ?? '',
    draft?.model ?? '',
  ].where((part) => part.trim().isNotEmpty).join(' ').capitalizeAllWords;
  return 'NOVO APARELHO — $draftName';
}

/// Itens do resumo "OS aberta com sucesso!", compartilhados entre o diálogo do
/// desktop e a bottom sheet do mobile.
List<WsDialogSummaryItem> _buildOrderSummaryItems({
  required NewOrderCustomer customer,
  required NewOrderDevice? existingDevice,
  required NewDeviceDraft? newDeviceDraft,
  required OrderSubmissionPayload payload,
}) {
  final originOrderId = int.tryParse(payload.originOrderId ?? '');
  return [
    WsDialogSummaryItem(label: 'Cliente', value: customer.name),
    WsDialogSummaryItem(
      label: 'Aparelho',
      value: _orderCreatedDeviceLabel(existingDevice, newDeviceDraft),
    ),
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
      value: payload.hasUrgency ? 'Urgente' : 'Normal',
    ),
    WsDialogSummaryItem(
      label: 'Revisão',
      value: !payload.isRevision
          ? 'Não'
          : originOrderId == null
          ? 'Sim'
          : 'Sim (origem ${newOrderOrderCode(originOrderId)})',
    ),
    WsDialogSummaryItem(
      label: 'Taxa de orçamento',
      value: payload.inspectionFee?.toBrCurrency ?? 'R\$ 0,00',
    ),
    if (payload.notes.isNotEmpty)
      WsDialogSummaryItem(label: 'Obs.', value: payload.notes),
  ];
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
    final dialog = WsDialog(
      title: 'OS aberta com sucesso!',
      subtitle: order.code,
      icon: Icons.check_circle_outline,
      tone: WsDialogTone.success,
      size: WsDialogSize.md,
      semanticsPrefix: 'newOrder.dialog',
      body: WsDialogSummaryList(
        semanticsIdentifier: 'newOrder.dialogSummary',
        items: _buildOrderSummaryItems(
          customer: customer,
          existingDevice: existingDevice,
          newDeviceDraft: newDeviceDraft,
          payload: payload,
        ),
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

    // Voltar e tocar fora agem como o X: fechar só o diálogo deixaria o
    // formulário preenchido e permitiria abrir a mesma OS de novo.
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onOpenOrder();
      },
      child: dialog,
    );
  }
}
