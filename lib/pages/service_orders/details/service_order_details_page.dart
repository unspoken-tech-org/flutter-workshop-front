import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/customer_device/input_customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/input_payment.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/update_service_order_input.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/order_photo_uploads_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_capture_sheet.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_picker.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_accordion.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/closed_order_banner.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/add_payment_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/confirm_delivery_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/contact_form_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/edit_accessories_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/edit_physical_device_dialog.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_notification.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/ready_notification_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/reclassify_revision_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/undo_closure_dialog.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/mobile_order_details_body.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/mobile_order_edit_view.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/mobile_order_summary_cards.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_header_and_device_card.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_operational_sections.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_payments_card.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_status_selector.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_tabs_section.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

/// Tela 2 — Detalhes da OS (Onda 2), no layout aprovado no protótipo.
class ServiceOrderDetailsPage extends StatefulWidget {
  static const String route = 'service_order_details';

  const ServiceOrderDetailsPage({
    super.key,
    required this.orderId,
    this.initialSection,
    this.photoCapture,
  });

  final int orderId;

  /// Câmera/galeria e compressão das fotos (celular); `null` sem captura.
  final PhotoCapture? photoCapture;

  /// Seção em que a tela abre (`?section=`). Ainda sem efeito no layout.
  final OrderDetailsSection? initialSection;

  @override
  State<ServiceOrderDetailsPage> createState() =>
      _ServiceOrderDetailsPageState();
}

class _ServiceOrderDetailsPageState extends State<ServiceOrderDetailsPage>
    with RefreshOnReturn<ServiceOrderDetailsPage> {
  late final ServiceOrderDetailsController _controller;
  final _scrollController = ScrollController();

  /// Mantém o estado da seção Fotos ao trocar entre 1 e 2 colunas.
  final _photosKey = GlobalKey(debugLabel: 'orderDetails.photos');

  /// Idem para a aba selecionada e para o rascunho do modo edição.
  final _tabsKey = GlobalKey<OrderTabsSectionState>(
    debugLabel: 'orderDetails.tabs',
  );
  final _mainCardKey = GlobalKey(debugLabel: 'orderDetails.mainCard');
  bool _isEditing = false;

  /// Envios de fotos: vivem com a página, não com o acordeão, para que
  /// recolher ou reconstruir a seção não perca nem interrompa um envio.
  OrderPhotoUploadsController? _photoUploads;
  bool _captureSheetOpen = false;

  @override
  void initState() {
    super.initState();
    final capture = widget.photoCapture;
    if (capture != null) {
      _photoUploads = OrderPhotoUploadsController(
        orderId: widget.orderId,
        repository: context.read<ServiceOrderPhotoRepository>(),
        capture: capture,
        clock: DateTime.now,
        localIdGenerator: () => const Uuid().v4(),
      );
    }
    _controller = ServiceOrderDetailsController(
      orderId: widget.orderId,
      serviceOrderRepository: context.read<ServiceOrderRepository>(),
      customerDeviceRepository: context.read<CustomerDeviceRepository>(),
      catalogRepository: context.read<CatalogRepository>(),
      whatsAppSessionRepository: context.read<WhatsAppSessionRepository>(),
    );
    unawaited(_controller.load());
    unawaited(_controller.loadCatalog());
    unawaited(_controller.loadNotificationSettings());
    unawaited(_controller.loadStatistics());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _photoUploads?.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Recarrega OS, alertas e configuração de notificação ao voltar de outra
  /// rota (por exemplo, depois de alterar o template ou o WhatsApp).
  @override
  Future<void> refreshOnReturn() async {
    await Future.wait([
      _controller.load(),
      _controller.loadStatistics(),
      _controller.loadNotificationSettings(),
    ]);
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    unawaited(
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      ),
    );
  }

  Future<bool> _confirmDelivery(OrderDetailsViewData data) async {
    final confirmed = await ConfirmDeliveryDialog.show(
      context,
      orderId: data.deviceCustomer.deviceId,
      warrantyDays: data.warrantyDays,
      existingDepartureDate: data.deviceCustomer.departureDate,
    );
    return confirmed == true && mounted;
  }

  Future<void> _handleReclassifyRevision(OrderDetailsViewData data) async {
    final dc = data.deviceCustomer;
    if (dc.isClosed) return;
    final turningOn = !dc.revision;
    if (turningOn && dc.payments.isNotEmpty) {
      SnackBarUtil().hideCurrent();
      SnackBarUtil().showError(
        'Remova ou estorne os pagamentos registrados antes de marcar como revisão.',
      );
      return;
    }
    final confirmed = await ReclassifyRevisionDialog.show(
      context,
      orderId: dc.deviceId,
      currentIsRevision: dc.revision,
      originOrder: data.effectiveOriginOrder,
    );
    if (confirmed != true || !mounted) return;
    await _controller.setRevision(
      revision: turningOn,
      originOrderId: turningOn ? data.effectiveOriginOrder?.orderId : null,
    );
  }

  Future<void> _handleSelectStatus(
    OrderDetailsViewData data,
    StatusEnum status,
  ) async {
    if (status == StatusEnum.delivered && !data.deviceCustomer.isClosed) {
      if (!await _confirmDelivery(data)) return;
    }
    final ready = await _confirmReadyNotification(data, status);
    if (!ready.proceed) return;
    await _controller.changeStatus(status, notification: ready.notification);
  }

  /// Fluxo 2: ao ir para `PRONTO` com o template habilitado, o modal oferece
  /// a mensagem automática. Sem template habilitado, nada é oferecido.
  Future<({bool proceed, StatusChangeNotification? notification})>
  _confirmReadyNotification(
    OrderDetailsViewData data,
    StatusEnum status,
  ) async {
    final dc = data.deviceCustomer;
    if (status == StatusEnum.ready && dc.deviceStatus != StatusEnum.ready) {
      // Relê o template e a conexão do WhatsApp imediatamente antes de abrir
      // o modal: o usuário pode ter mudado isso em Configurações → Mensagens
      // enquanto a OS estava aberta.
      await _controller.loadNotificationSettings();
      if (!mounted) return (proceed: false, notification: null);
    }
    final template = _controller.readyTemplate;
    final variables = _controller.readyMessageVariables();
    if (status != StatusEnum.ready ||
        dc.deviceStatus == StatusEnum.ready ||
        template == null ||
        variables == null) {
      return (proceed: true, notification: null);
    }
    final result = await ReadyNotificationDialog.show(
      context,
      orderId: dc.deviceId,
      renderedMessage: template.render(variables),
      templateBody: template.body,
      variables: variables,
      customerPhones: dc.customerPhones,
      blockedReasons: _controller.readyNotificationBlockedReasons,
      hasUnsavedChanges: _isEditing,
    );
    if (result == null || !mounted) return (proceed: false, notification: null);
    return (proceed: true, notification: result);
  }

  Future<void> _handleUndoClosure(OrderDetailsViewData data) async {
    final remaining = data.undoRemaining;
    if (remaining == null) return;
    final confirmed = await UndoClosureDialog.show(
      context,
      orderId: data.deviceCustomer.deviceId,
      remaining: remaining,
      currentStatus: data.deviceCustomer.deviceStatus,
      previousStatus: data.previousStatusBeforeClose ?? StatusEnum.inProgress,
      restoredWarrantyDays: data.warrantyDaysBeforeClose,
    );
    if (confirmed != true || !mounted) return;
    await _controller.undoClose();
  }

  Future<void> _handleEditPhysicalDevice(OrderDetailsViewData data) async {
    final updated = await EditPhysicalDeviceDialog.show(
      context,
      device: data.physicalDevice,
      orderCount: data.deviceHistory.length + 1,
    );
    if (updated == null || !mounted) return;
    final voltageChanged = updated.voltage != data.physicalDevice.voltage;
    await _controller.updatePhysicalDevice(
      UpdateCustomerDeviceInput(
        colors: updated.colors,
        serialNumber: updated.serialNumber,
        label: updated.label,
        physicalNotes: updated.physicalNotes,
        voltage: voltageChanged ? updated.voltage : null,
        clearVoltage:
            voltageChanged &&
            updated.voltage == null &&
            data.physicalDevice.voltage != null,
      ),
    );
  }

  Future<void> _handleEditAccessories(OrderDetailsViewData data) async {
    final updated = await EditAccessoriesDialog.show(
      context,
      orderId: data.deviceCustomer.deviceId,
      initialAccessories: data.accessories,
      catalog: _controller.catalog.accessories,
    );
    if (updated == null || !mounted) return;
    await _controller.updateAccessories(updated);
  }

  InputCustomerContact _contactInput(int orderId, ContactFormResult result) {
    return InputCustomerContact(
      deviceId: orderId,
      contactType: ContactType.tryParse(result.type)?.name ?? result.type,
      technicianId: _controller.technicianIdByName(result.technicianName),
      phoneNumber: result.phone,
      phoneId: result.phoneId,
      message: result.conversation,
      contactStatus: result.hasMadeContact
          ? ContactStatus.realizado.name
          : ContactStatus.pendente.name,
      deviceStatus: result.deviceStatus.dbName,
      contactDate: result.lastContact,
    );
  }

  /// Atalho `wa.me` do cabeçalho: além de abrir a conversa (feito pelo botão
  /// de WhatsApp), registra o contato com o canal Mensagem, o telefone clicado
  /// e a data/hora atuais. Em OS encerrada o contato é bloqueado, então só o
  /// WhatsApp abre.
  Future<void> _handleWhatsAppQuickAction(
    OrderDetailsViewData data,
    CustomerPhones phone,
  ) async {
    final dc = data.deviceCustomer;
    if (dc.isClosed) return;
    final result = await ContactFormDialog.show(
      context,
      orderId: dc.deviceId,
      currentOrderStatus: dc.deviceStatus,
      customerPhones: dc.customerPhones,
      technicians: _controller.catalog.technicians,
      initialTechnicianName: dc.technicianName,
      initialContactType: ContactType.mensagem,
      initialPhone: phone,
      initialDate: DateTime.now(),
    );
    if (result == null || !mounted) return;
    await _handleAddContact(data, result);
  }

  Future<void> _handleAddContact(
    OrderDetailsViewData data,
    ContactFormResult result,
  ) async {
    if (result.deviceStatus == StatusEnum.delivered &&
        !data.deviceCustomer.isClosed) {
      if (!await _confirmDelivery(data)) return;
    }
    await _controller.addContact(
      _contactInput(data.deviceCustomer.deviceId, result),
    );
  }

  Future<void> _handleEditContact(
    OrderDetailsViewData data,
    int contactId,
    ContactFormResult result,
  ) async {
    final contacts = data.deviceCustomer.customerContacts;
    final isNewest = contacts.isNotEmpty && contacts.first.id == contactId;
    if (isNewest &&
        result.deviceStatus == StatusEnum.delivered &&
        !data.deviceCustomer.isClosed) {
      if (!await _confirmDelivery(data)) return;
    }
    await _controller.editContact(
      contactId,
      _contactInput(data.deviceCustomer.deviceId, result),
    );
  }

  /// "Tirar foto": folha Nova foto → câmera/galeria → envio.
  Future<void> _takePhoto(OrderPhotosInfo info) async {
    final uploads = _photoUploads;
    // Toque duplo (botão ou atalho): uma folha só.
    if (uploads == null || uploads.isPicking || _captureSheetOpen) return;
    _captureSheetOpen = true;
    final PhotoCaptureRequest? request;
    try {
      request = await PhotoCaptureSheet.show(
        context,
        technicians: info.technicians,
        initialTechnicianName: info.defaultTechnicianName,
      );
    } finally {
      _captureSheetOpen = false;
    }
    if (request == null || !mounted) return;
    final technicianId = info.technicianIdByName(request.technicianName);
    if (technicianId == null) return;
    await uploads.capture(
      source: request.source,
      category: request.category,
      technicianId: technicianId,
    );
  }

  void _openOrder(int orderId) {
    unawaited(WsNavigator.pushServiceOrderDetails(context, orderId));
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 800;
    final currentOrder = _controller.order;
    final focusedMobileEdit =
        isMobile &&
        _isEditing &&
        currentOrder != null &&
        !currentOrder.status.isClosed;
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<ServiceOrderDetailsController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          hideMobileAppBar: focusedMobileEdit,
          hasMobileFooter: true,
          mobileTitle: Consumer<ServiceOrderDetailsController>(
            builder: (context, controller, _) => WsMobileAppBarTitle(
              controller.order == null
                  ? 'Detalhes da OS'
                  : orderCodeLabel(controller.order!.id),
              mono: controller.order != null,
            ),
          ),
          mobileActions: [
            Consumer<ServiceOrderDetailsController>(
              builder: (context, controller, _) {
                final order = controller.order;
                if (order == null || controller.isLoading) {
                  return const SizedBox.shrink();
                }
                return ConstrainedBox(
                  // Voltar + código da OS cabem sempre ao lado.
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width - 170,
                  ),
                  child: order.status.isClosed
                      ? OrderStatusLockedPill(status: order.status)
                      : OrderStatusSelector(
                          status: order.status,
                          onSelect: (status) => unawaited(
                            _handleSelectStatus(
                              orderDetailsViewDataFrom(order),
                              status,
                            ),
                          ),
                        ),
                );
              },
            ),
          ],
          floatingActionButton: isMobile
              ? null
              : Semantics(
                  identifier: 'orderDetails.scrollToTop',
                  child: FloatingActionButton(
                    backgroundColor: WsColors.surface,
                    foregroundColor: WsColors.primary,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(WsRadius.md),
                      side: const BorderSide(color: WsColors.border),
                    ),
                    onPressed: _scrollToTop,
                    child: const Icon(Symbols.arrow_upward, size: 20),
                  ),
                ),
          floatingActionButtonLocation: isMobile
              ? null
              : FloatingActionButtonLocation.endFloat,
          child: Consumer<ServiceOrderDetailsController>(
            builder: (context, controller, _) {
              if (controller.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              final order = controller.order;
              if (order == null) {
                return const Center(
                  child: Text('Ordem de serviço não encontrada.'),
                );
              }
              final data = orderDetailsViewDataFrom(order);
              final photosInfo = OrderPhotosInfo(
                orderId: order.id,
                title:
                    '${orderCodeLabel(order.id)} · '
                    '${data.deviceCustomer.typeName} '
                    '${data.deviceCustomer.brandName} · '
                    '${data.deviceCustomer.modelName}',
                closedLabel: switch (order.status) {
                  StatusEnum.delivered => 'OS entregue',
                  StatusEnum.disposed => 'OS descartada',
                  _ => null,
                },
                technicians: controller.catalog.technicians,
                defaultTechnicianName: data.deviceCustomer.technicianName,
                technicianIdByName: controller.technicianIdByName,
              );
              return Provider<OrderDetailsCatalog>.value(
                value: controller.catalog,
                child: _OrderDetailsBody(
                  data: data,
                  scrollController: _scrollController,
                  photosKey: _photosKey,
                  tabsKey: _tabsKey,
                  mainCardKey: _mainCardKey,
                  openPhotos:
                      widget.initialSection == OrderDetailsSection.photos,
                  photosInfo: photosInfo,
                  photoUploads: _photoUploads,
                  onTakePhoto: _photoUploads == null
                      ? null
                      : () => unawaited(_takePhoto(photosInfo)),
                  isEditing: _isEditing,
                  operationalAlerts: controller.operationalAlerts,
                  onStartEditing: () => setState(() => _isEditing = true),
                  onCancelEditing: () => setState(() => _isEditing = false),
                  onSave: (input) async {
                    final ok = await controller.updateOrder(input);
                    if (ok && mounted) setState(() => _isEditing = false);
                  },
                  technicianIdByName: controller.technicianIdByName,
                  onToggleUrgency: () =>
                      unawaited(controller.setUrgency(!order.urgency)),
                  onTapRevision: () =>
                      unawaited(_handleReclassifyRevision(data)),
                  onSelectStatus: (status) =>
                      unawaited(_handleSelectStatus(data, status)),
                  onEditPhysicalDevice: () =>
                      unawaited(_handleEditPhysicalDevice(data)),
                  onEditAccessories: () =>
                      unawaited(_handleEditAccessories(data)),
                  onTapOrder: _openOrder,
                  onTapCustomer: () => WsNavigator.pushCustomerDetail(
                    context,
                    order.customer.id,
                  ),
                  onTapWhatsApp: (phone) =>
                      unawaited(_handleWhatsAppQuickAction(data, phone)),
                  onUndoClosure: () => unawaited(_handleUndoClosure(data)),
                  onOpenNewOrder: () => WsNavigator.pushNewServiceOrder(
                    context,
                    customerId: order.customer.id,
                    customerDeviceId: order.customerDevice.id,
                    originOrderId: data.isWithinWarranty ? order.id : null,
                  ),
                  onUpdateDepartureDate: (date) =>
                      unawaited(controller.correctDepartureDate(date)),
                  onAddPayment: (result) => unawaited(
                    controller.addPayment(
                      InputPayment(
                        deviceId: order.id,
                        value: result.amount,
                        paymentType: result.paymentType,
                        category: result.category,
                        paymentDate: result.paymentDate,
                        receivedBy: result.receivedBy,
                      ),
                    ),
                  ),
                  onAddContact: (result) =>
                      unawaited(_handleAddContact(data, result)),
                  onEditContact: (contactId, result) =>
                      unawaited(_handleEditContact(data, contactId, result)),
                  onMarkContactSent: (contactId) =>
                      unawaited(controller.markContactSent(contactId)),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _OrderDetailsBody extends StatelessWidget {
  const _OrderDetailsBody({
    required this.data,
    required this.scrollController,
    required this.photosKey,
    required this.tabsKey,
    required this.mainCardKey,
    required this.openPhotos,
    required this.photosInfo,
    this.photoUploads,
    this.onTakePhoto,
    required this.isEditing,
    this.operationalAlerts,
    required this.onStartEditing,
    required this.onCancelEditing,
    required this.onSave,
    required this.technicianIdByName,
    required this.onToggleUrgency,
    required this.onTapRevision,
    required this.onSelectStatus,
    required this.onEditPhysicalDevice,
    required this.onEditAccessories,
    required this.onTapOrder,
    required this.onTapCustomer,
    required this.onTapWhatsApp,
    required this.onUndoClosure,
    required this.onOpenNewOrder,
    required this.onUpdateDepartureDate,
    required this.onAddPayment,
    required this.onAddContact,
    required this.onEditContact,
    required this.onMarkContactSent,
  });

  final OrderDetailsViewData data;
  final ScrollController scrollController;
  final GlobalKey photosKey;
  final GlobalKey<OrderTabsSectionState> tabsKey;
  final GlobalKey mainCardKey;

  /// Abre (e rola até) a seção Fotos no celular: chegada pelo QR.
  final bool openPhotos;
  final OrderPhotosInfo photosInfo;

  /// Envios de fotos do celular e o "Tirar foto" (WORKS-116).
  final OrderPhotoUploadsController? photoUploads;
  final VoidCallback? onTakePhoto;
  final bool isEditing;
  final OperationalAlerts? operationalAlerts;
  final VoidCallback onStartEditing;
  final VoidCallback onCancelEditing;
  final ValueChanged<UpdateServiceOrderInput> onSave;
  final int? Function(String? name) technicianIdByName;
  final VoidCallback onToggleUrgency;
  final VoidCallback onTapRevision;
  final ValueChanged<StatusEnum> onSelectStatus;
  final VoidCallback onEditPhysicalDevice;
  final VoidCallback onEditAccessories;
  final ValueChanged<int> onTapOrder;
  final VoidCallback onTapCustomer;
  final ValueChanged<CustomerPhones> onTapWhatsApp;
  final VoidCallback onUndoClosure;
  final VoidCallback onOpenNewOrder;
  final ValueChanged<DateTime> onUpdateDepartureDate;
  final ValueChanged<AddPaymentResult> onAddPayment;
  final ValueChanged<ContactFormResult> onAddContact;
  final void Function(int contactId, ContactFormResult result) onEditContact;
  final ValueChanged<int> onMarkContactSent;

  /// Mensagens dos envios de fotos (erros de câmera, envio, limite).
  Widget _withUploadMessages(Widget child) {
    final uploads = photoUploads;
    if (uploads == null) return child;
    return UiMessageListener(source: uploads, child: child);
  }

  void _saveOrder({
    required String problem,
    required String budget,
    required String observation,
    required int? warrantyDays,
    required Money? budgetFee,
    required Money? serviceValue,
    required String? technicianName,
    required DateTime? entryDate,
  }) {
    final dc = data.deviceCustomer;
    onSave(
      UpdateServiceOrderInput(
        problem: problem,
        budget: budget,
        observation: observation,
        warrantyDays: warrantyDays,
        budgetFee: dc.revision ? null : budgetFee,
        serviceValue: dc.revision ? null : serviceValue,
        technicianId: technicianIdByName(technicianName),
        entryDate: entryDate,
      ),
    );
  }

  /// Abre a aba Contatos e rola até ela (aviso de falha do WhatsApp).
  void _revealContacts() {
    tabsKey.currentState?.showContacts();
    final tabsContext = tabsKey.currentContext;
    if (tabsContext == null) return;
    unawaited(
      Scrollable.ensureVisible(
        tabsContext,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      ),
    );
  }

  /// Largura mínima da janela com o card Fotos do desktop; abaixo dela entra
  /// o acordeão do celular ([OrderPhotosAccordion]) e o layout mobile.
  static const double photosBreakpoint = 800;

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isTabletUp = screenWidth >= 800;
    final showPhotos = screenWidth >= photosBreakpoint;
    if (!showPhotos) {
      if (isEditing && !dc.isClosed) {
        return MobileOrderEditView(
          data: data,
          scrollController: scrollController,
          onCancelEditing: onCancelEditing,
          onSave: _saveOrder,
        );
      }
      final photosCard = _withUploadMessages(
        OrderPhotosAccordion(
          info: photosInfo,
          initiallyExpanded: openPhotos,
          onTakePhoto: onTakePhoto,
          uploads: photoUploads,
        ),
      );
      final tabsSection = OrderTabsSection(
        key: tabsKey,
        data: data,
        onAddContact: onAddContact,
        onEditContact: onEditContact,
        onMarkContactSent: onMarkContactSent,
        onTapOrder: onTapOrder,
        compact: true,
      );
      final paymentsCard = OrderPaymentsCard(
        deviceCustomer: dc,
        onAddPayment: onAddPayment,
        collapsible: true,
      );
      final hasFailedNotification =
          !dc.isClosed && dc.customerContacts.any((c) => c.isDeliveryFailed);
      return MobileOrderDetailsBody(
        data: data,
        operationalAlerts: operationalAlerts,
        scrollController: scrollController,
        banners: [
          if (dc.isClosed)
            ClosedOrderBanner(
              data: data,
              onUndoClosure: data.canUndoClosure ? onUndoClosure : null,
              onOpenNewOrder: onOpenNewOrder,
            ),
          if (hasFailedNotification)
            MobileFailedNotificationBanner(onTap: _revealContacts),
        ],
        deviceCard: MobileOrderDeviceCard(
          data: data,
          onToggleUrgency: onToggleUrgency,
          onTapRevision: onTapRevision,
          onEditPhysicalDevice: onEditPhysicalDevice,
          onTapOriginOrder: onTapOrder,
        ),
        customerCard: MobileOrderCustomerCard(
          data: data,
          onTapCustomer: onTapCustomer,
          onTapWhatsApp: onTapWhatsApp,
        ),
        photosCard: photosCard,
        paymentsCard: paymentsCard,
        tabsSection: tabsSection,
        onStartEditing: onStartEditing,
        onUpdateDepartureDate: onUpdateDepartureDate,
        onEditAccessories: onEditAccessories,
      );
    }

    final Widget photosCard = OrderPhotosScope(
      key: photosKey,
      info: photosInfo,
      child: const OrderPhotosCard(),
    );

    final tabsSection = OrderTabsSection(
      key: tabsKey,
      data: data,
      onAddContact: onAddContact,
      onEditContact: onEditContact,
      onMarkContactSent: onMarkContactSent,
      onTapOrder: onTapOrder,
    );
    final paymentsCard = OrderPaymentsCard(
      deviceCustomer: dc,
      onAddPayment: onAddPayment,
    );

    return SingleChildScrollView(
      controller: scrollController,
      padding: EdgeInsets.symmetric(
        horizontal: isTabletUp ? WsSpacing.xxl : WsSpacing.lg,
        vertical: isTabletUp ? WsSpacing.xl : WsSpacing.lg,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.xl,
            children: [
              if (dc.isClosed)
                ClosedOrderBanner(
                  data: data,
                  onUndoClosure: data.canUndoClosure ? onUndoClosure : null,
                  onOpenNewOrder: onOpenNewOrder,
                ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 1050;
                  final mainOrderCard = WsCard(
                    key: mainCardKey,
                    padding: EdgeInsets.all(isWide ? 24 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 20,
                      children: [
                        if (isEditing) const OrderEditingBanner(),
                        OrderHeaderAndDeviceCard(
                          data: data,
                          operationalAlerts: operationalAlerts,
                          onToggleUrgency: onToggleUrgency,
                          onTapRevision: onTapRevision,
                          onSelectStatus: onSelectStatus,
                          onEditPhysicalDevice: onEditPhysicalDevice,
                          onEditAccessories: onEditAccessories,
                          onTapOriginOrder: onTapOrder,
                          onTapCustomer: onTapCustomer,
                          onTapWhatsApp: onTapWhatsApp,
                        ),
                        OrderOperationalSections(
                          data: data,
                          isEditing: isEditing,
                          onStartEditing: onStartEditing,
                          onCancelEditing: onCancelEditing,
                          onUpdateDepartureDate: onUpdateDepartureDate,
                          onSave: _saveOrder,
                        ),
                      ],
                    ),
                  );
                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: WsSpacing.xl,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: WsSpacing.xl,
                            children: [mainOrderCard, tabsSection],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: WsSpacing.xl,
                            children: [paymentsCard, photosCard],
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: WsSpacing.xl,
                    children: [
                      mainOrderCard,
                      paymentsCard,
                      photosCard,
                      tabsSection,
                    ],
                  );
                },
              ),
              const SizedBox(height: WsSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}
