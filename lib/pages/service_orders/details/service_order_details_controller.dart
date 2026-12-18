import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/validation/catalog_validation_error.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/models/customer_device/input_customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/input_payment.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_key.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_notification.dart';
import 'package:flutter_workshop_front/models/service_order/update_service_order_input.dart';
import 'package:flutter_workshop_front/models/whatsapp/auto_notification_policy.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';

class ServiceOrderDetailsController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  ServiceOrderDetailsController({
    required this.orderId,
    required ServiceOrderRepository serviceOrderRepository,
    required CustomerDeviceRepository customerDeviceRepository,
    required CatalogRepository catalogRepository,
    required WhatsAppSessionRepository whatsAppSessionRepository,
  }) : _orderRepo = serviceOrderRepository,
       _deviceRepo = customerDeviceRepository,
       _catalogRepo = catalogRepository,
       _whatsAppSessionRepository = whatsAppSessionRepository {
    loadCommand = Command<void, ServiceOrder>(_load)
      ..addListener(notifyListeners);
    updateCommand = Command<UpdateServiceOrderInput, ServiceOrder>(_update)
      ..addListener(notifyListeners);
    changeStatusCommand =
        Command<
            ({StatusEnum status, StatusChangeNotification? notification}),
            ServiceOrder
          >(_changeStatus)
          ..addListener(notifyListeners);
    undoCloseCommand = Command<void, ServiceOrder>(_undoClose)
      ..addListener(notifyListeners);
    correctDepartureCommand = Command<DateTime, ServiceOrder>(_correctDeparture)
      ..addListener(notifyListeners);
    setUrgencyCommand = Command<bool, ServiceOrder>(_setUrgency)
      ..addListener(notifyListeners);
    setRevisionCommand =
        Command<({bool revision, int? originOrderId}), ServiceOrder>(
          _setRevision,
        )..addListener(notifyListeners);
    updateDeviceCommand = Command<UpdateCustomerDeviceInput, void>(
      _updateDevice,
    )..addListener(notifyListeners);
    addPaymentCommand = Command<InputPayment, void>(_addPayment)
      ..addListener(notifyListeners);
    addContactCommand = Command<InputCustomerContact, void>(_addContact)
      ..addListener(notifyListeners);
  }

  final int orderId;
  final ServiceOrderRepository _orderRepo;
  final CustomerDeviceRepository _deviceRepo;
  final CatalogRepository _catalogRepo;
  final WhatsAppSessionRepository _whatsAppSessionRepository;

  OrderDetailsCatalog _catalog = const OrderDetailsCatalog();
  Map<String, int> _technicianIds = const {};

  /// Técnicos e acessórios cadastrados para os formulários da tela.
  OrderDetailsCatalog get catalog => _catalog;

  /// Id do técnico pelo nome exibido nos formulários.
  int? technicianIdByName(String? name) =>
      name == null ? null : _technicianIds[name];

  late final Command<void, ServiceOrder> loadCommand;
  late final Command<UpdateServiceOrderInput, ServiceOrder> updateCommand;
  late final Command<
    ({StatusEnum status, StatusChangeNotification? notification}),
    ServiceOrder
  >
  changeStatusCommand;
  late final Command<void, ServiceOrder> undoCloseCommand;
  late final Command<DateTime, ServiceOrder> correctDepartureCommand;
  late final Command<bool, ServiceOrder> setUrgencyCommand;
  late final Command<({bool revision, int? originOrderId}), ServiceOrder>
  setRevisionCommand;
  late final Command<UpdateCustomerDeviceInput, void> updateDeviceCommand;
  late final Command<InputPayment, void> addPaymentCommand;
  late final Command<InputCustomerContact, void> addContactCommand;

  ServiceOrder? _order;
  ServiceOrder? get order => _order;
  bool get isLoading => loadCommand.running && _order == null;

  OperationalAlerts? _operationalAlerts;

  /// Alertas e ciclo médio de reparo (WORKS-12); `null` enquanto não carregou
  /// ou quando a API não expõe o objeto.
  OperationalAlerts? get operationalAlerts => _operationalAlerts;

  /// Carrega o ciclo médio de reparo do tipo do aparelho da OS.
  ///
  /// É informação acessória: em falha o detalhe segue sem o indicador e
  /// nenhum aviso é exibido.
  Future<void> loadStatistics() async {
    final result = await _orderRepo.getStatistics();
    if (result case Ok(:final value)) {
      _operationalAlerts = value.operationalAlerts;
      notifyListeners();
    }
  }

  /// Decision 13: payments are disabled on revision orders. R33: payments are
  /// allowed on delivered orders and blocked only on disposed ones.
  bool get canAddPayment {
    final current = _order;
    if (current == null) return false;
    return !current.revision && current.status != StatusEnum.disposed;
  }

  /// Calculates the warranty end date for the pre-delivery modal (Decision 13).
  DateTime? previewWarrantyUntil(DateTime referenceDate) {
    final days = _order?.warrantyDays;
    if (days == null || days <= 0) return null;
    final base = _order?.departureDate ?? referenceDate;
    return DateTime(base.year, base.month, base.day).add(Duration(days: days));
  }

  Future<void> load() => loadCommand.execute(null);

  NotificationTemplate? _readyTemplate;
  WhatsAppSession? _whatsAppSession;

  /// Template `SERVICE_ORDER_READY` quando habilitado; `null` desabilitado ou
  /// indisponível — o modal de `PRONTO` então não oferece o envio.
  NotificationTemplate? get readyTemplate =>
      _readyTemplate?.enabled == true ? _readyTemplate : null;

  /// Template + conexão do WhatsApp que liberam o envio no modal de `PRONTO`.
  AutoNotificationPolicy get readyNotificationPolicy =>
      AutoNotificationPolicy.from(
        template: _readyTemplate,
        session: _whatsAppSession,
      );

  /// Motivos exibidos no toggle bloqueado do modal de `PRONTO`.
  List<String> get readyNotificationBlockedReasons =>
      readyNotificationPolicy.messages;

  /// Consulta o template do aviso de OS pronta e a conexão do WhatsApp; falha
  /// apenas bloqueia o envio automático no modal. Chamadas concorrentes
  /// reaproveitam a consulta em andamento.
  Future<void> loadNotificationSettings() {
    return _notificationSettingsInFlight ??= _loadNotificationSettings()
        .whenComplete(() {
          _notificationSettingsInFlight = null;
        });
  }

  Future<void>? _notificationSettingsInFlight;

  Future<void> _loadNotificationSettings() async {
    final templateResult = await _orderRepo.getNotificationTemplate(
      NotificationTemplateKey.serviceOrderReady.apiValue,
    );
    // Em falha mantém o último template conhecido: uma releitura sem rede
    // imediatamente antes do modal não deve esconder o envio já configurado.
    if (templateResult case Ok(:final value)) _readyTemplate = value;
    final sessionResult = await _whatsAppSessionRepository.status();
    _whatsAppSession = switch (sessionResult) {
      Ok(:final value) => value,
      Err() => null,
    };
    notifyListeners();
  }

  /// Prévia da mensagem `PRONTO` com os dados reais da OS (mesmas regras da
  /// API: saldo = valor do serviço − pagamentos de serviços).
  NotificationTemplateVariables? readyMessageVariables() {
    final current = _order;
    if (current == null) return null;
    final paidForServices = current.payments
        .where(
          (p) => p.category.toLowerCase() == PaymentCategory.service.dbName,
        )
        .fold(Money.zero, (sum, p) => sum + p.paymentValue);
    final balance = current.serviceValue - paidForServices;
    return NotificationTemplateVariables(
      customer: current.customer.name,
      order: '${current.id}',
      device: NotificationTemplateVariables.describeDevice(
        current.customerDevice.type,
        current.customerDevice.brand,
        current.customerDevice.model,
      ),
      amount: current.serviceValue,
      balance: balance.isPositive ? balance : Money.zero,
      accessories: NotificationTemplateVariables.formatAccessories([
        for (final accessory in current.accessories) accessory.name,
      ]),
      defect: NotificationTemplateVariables.orDefault(
        current.problem,
        'defeito não informado',
      ),
      report: NotificationTemplateVariables.orDefault(
        current.budget,
        'laudo não informado',
      ),
      warranty: NotificationTemplateVariables.formatWarranty(
        current.warrantyUntil,
      ),
    );
  }

  /// Confirma o envio manual de uma notificação automática que falhou e
  /// recarrega a OS para tirar o alerta do card.
  Future<bool> markContactSent(int contactId) async {
    final result = await _orderRepo.markContactSent(contactId);
    switch (result) {
      case Ok():
        emitSuccess('Contato marcado como enviado.');
        await load();
        return true;
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível marcar o contato como enviado.');
        return false;
    }
  }

  /// Carrega as listas de apoio; falha aqui só deixa os seletores vazios.
  Future<void> loadCatalog() async {
    final technicians = await _catalogRepo.getTechnicians();
    final accessories = await _orderRepo.searchAccessories();
    final ids = <String, int>{};
    if (technicians case Ok(:final value)) {
      for (final t in value) {
        ids[t.name] = t.id;
      }
    }
    _technicianIds = ids;
    _catalog = OrderDetailsCatalog(
      technicians: ids.keys.toList(),
      accessories: switch (accessories) {
        Ok(:final value) => [for (final a in value.results) a.name],
        Err() => const [],
      },
    );
    notifyListeners();
  }

  /// Atualiza só os acessórios da OS.
  Future<bool> updateAccessories(List<String> accessories) =>
      updateOrder(UpdateServiceOrderInput(accessories: accessories));

  /// Edita um contato já registrado na OS.
  Future<bool> editContact(int contactId, InputCustomerContact contact) async {
    final result = await _orderRepo.updateContact(contactId, contact);
    switch (result) {
      case Ok():
        emitSuccess('Contato atualizado.');
        await load();
        return true;
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível atualizar o contato.');
        return false;
    }
  }

  Future<Result<ServiceOrder>> _load(void _) async {
    final result = await _orderRepo.getById(orderId);
    switch (result) {
      case Ok(:final value):
        _order = value;
        notifyListeners();
        return Ok(value);
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível carregar os detalhes da OS.');
        return Err(failure);
    }
  }

  Future<bool> updateOrder(UpdateServiceOrderInput input) async {
    final res = await updateCommand.execute(input);
    return res is Ok<ServiceOrder>;
  }

  Future<Result<ServiceOrder>> _update(UpdateServiceOrderInput input) async {
    final result = await _orderRepo.update(orderId, input);
    return _applyMutationResult(
      result,
      successMessage: 'Ordem de serviço atualizada.',
      fallbackError: 'Não foi possível atualizar a OS.',
    );
  }

  /// Altera o status; [notification] leva os campos opcionais da mensagem
  /// automática (transição para `PRONTO` com template habilitado).
  Future<bool> changeStatus(
    StatusEnum status, {
    StatusChangeNotification? notification,
  }) async {
    final res = await changeStatusCommand.execute((
      status: status,
      notification: notification,
    ));
    return res is Ok<ServiceOrder>;
  }

  Future<Result<ServiceOrder>> _changeStatus(
    ({StatusEnum status, StatusChangeNotification? notification}) args,
  ) async {
    final status = args.status;
    final result = await _orderRepo.changeStatus(
      orderId,
      status,
      notification: args.notification,
    );
    final notified = args.notification?.notifyCustomer == true;
    final applied = _applyMutationResult(
      result,
      successMessage: notified
          ? 'Status alterado para ${status.displayName}. '
                'Envio da mensagem registrado na aba Contatos.'
          : 'Status alterado para ${status.displayName}.',
      fallbackError: 'Não foi possível alterar o status.',
    );
    if (notified && applied is Ok<ServiceOrder>) {
      final refreshed = await _orderRepo.getById(orderId);
      if (refreshed case Ok(:final value)) {
        _order = value;
        notifyListeners();
      }
    }
    return applied;
  }

  Future<bool> undoClose() async {
    final res = await undoCloseCommand.execute(null);
    return res is Ok<ServiceOrder>;
  }

  Future<Result<ServiceOrder>> _undoClose(void _) async {
    final result = await _orderRepo.undoClose(orderId);
    return _applyMutationResult(
      result,
      successMessage: 'Encerramento desfeito.',
      fallbackError: 'Não foi possível desfazer o encerramento.',
    );
  }

  Future<bool> correctDepartureDate(DateTime date) async {
    final res = await correctDepartureCommand.execute(date);
    return res is Ok<ServiceOrder>;
  }

  Future<Result<ServiceOrder>> _correctDeparture(DateTime date) async {
    final result = await _orderRepo.correctDepartureDate(orderId, date);
    return _applyMutationResult(
      result,
      successMessage: 'Data de saída corrigida.',
      fallbackError: 'Não foi possível corrigir a data de saída.',
    );
  }

  Future<bool> setUrgency(bool urgency) async {
    final res = await setUrgencyCommand.execute(urgency);
    return res is Ok<ServiceOrder>;
  }

  Future<Result<ServiceOrder>> _setUrgency(bool urgency) async {
    final result = await _orderRepo.setUrgency(orderId, urgency: urgency);
    return _applyMutationResult(
      result,
      successMessage: urgency
          ? 'OS marcada como urgente.'
          : 'Urgência removida.',
      fallbackError: 'Não foi possível atualizar a urgência.',
    );
  }

  Future<bool> setRevision({required bool revision, int? originOrderId}) async {
    final res = await setRevisionCommand.execute((
      revision: revision,
      originOrderId: originOrderId,
    ));
    return res is Ok<ServiceOrder>;
  }

  Future<Result<ServiceOrder>> _setRevision(
    ({bool revision, int? originOrderId}) args,
  ) async {
    final result = await _orderRepo.setRevision(
      orderId,
      revision: args.revision,
      originOrderId: args.originOrderId,
    );
    switch (result) {
      case Ok(:final value):
        _order = value;
        notifyListeners();
        if (value.hasWarrantyExpiredWarning) {
          emitSuccess(
            'OS marcada como revisão (aviso: garantia de origem vencida).',
          );
        } else if (value.hasWarrantyNoneWarning) {
          emitSuccess(
            'OS marcada como revisão (aviso: OS de origem sem garantia).',
          );
        } else {
          emitSuccess(
            args.revision
                ? 'OS marcada como revisão.'
                : 'Marcação de revisão removida.',
          );
        }
        return Ok(value);
      case Err(:final failure):
        emitFailure(failure, _friendlyConflictMessage(failure));
        return Err(failure);
    }
  }

  Future<bool> updatePhysicalDevice(UpdateCustomerDeviceInput input) async {
    final res = await updateDeviceCommand.execute(input);
    return res is Ok<void>;
  }

  Future<Result<void>> _updateDevice(UpdateCustomerDeviceInput input) async {
    final deviceId = _order?.customerDevice.id;
    if (deviceId == null) return const Ok(null);
    final result = await _deviceRepo.update(deviceId, input);
    switch (result) {
      case Ok():
        emitSuccess('Dados do aparelho atualizados.');
        await load();
        return const Ok(null);
      case Err(:final failure):
        final catalogError = catalogValidationErrorMessage(failure);
        if (catalogError != null) {
          emitError(catalogError);
        } else {
          emitFailure(failure, 'Não foi possível atualizar o aparelho.');
        }
        return Err(failure);
    }
  }

  Future<bool> addPayment(InputPayment payment) async {
    if (!canAddPayment) {
      emitError(
        'Não é possível lançar pagamento em OS de revisão ou descartada.',
      );
      return false;
    }
    final res = await addPaymentCommand.execute(payment);
    return res is Ok<void>;
  }

  Future<Result<void>> _addPayment(InputPayment payment) async {
    final result = await _orderRepo.createPayment(payment);
    switch (result) {
      case Ok():
        emitSuccess('Pagamento registrado.');
        await load();
        return const Ok(null);
      case Err(:final failure):
        emitFailure(failure, _friendlyConflictMessage(failure));
        return Err(failure);
    }
  }

  Future<bool> addContact(InputCustomerContact contact) async {
    final res = await addContactCommand.execute(contact);
    return res is Ok<void>;
  }

  Future<Result<void>> _addContact(InputCustomerContact contact) async {
    final result = await _orderRepo.createContact(contact);
    switch (result) {
      case Ok():
        emitSuccess('Contato registrado.');
        await load();
        return const Ok(null);
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível registrar o contato.');
        return Err(failure);
    }
  }

  Result<ServiceOrder> _applyMutationResult(
    Result<ServiceOrder> result, {
    required String successMessage,
    required String fallbackError,
  }) {
    switch (result) {
      case Ok(:final value):
        _order = value;
        notifyListeners();
        emitSuccess(successMessage);
        return Ok(value);
      case Err(:final failure):
        emitFailure(failure, _friendlyConflictMessage(failure, fallbackError));
        return Err(failure);
    }
  }

  String _friendlyConflictMessage(
    AppFailure failure, [
    String fallback = 'Operação não permitida para esta OS.',
  ]) {
    if (failure is ConflictFailure) {
      return switch (failure.code) {
        'service-order.revision-not-chargeable' =>
          'OS de revisão não permite cobrança de valores ou pagamentos.',
        'service-order.has-payments' =>
          'Não é possível marcar como revisão: a OS já possui pagamentos.',
        'service-order.undo-window-expired' =>
          'O prazo para desfazer o encerramento expirou.',
        'service-order.has-subsequent-order' =>
          'Não é possível desfazer: já existe outra OS posterior neste aparelho.',
        'service-order.closed' => 'OS encerrada não permite esta alteração.',
        _ => failure.message.isNotEmpty ? failure.message : fallback,
      };
    }
    return fallback;
  }

  @override
  void dispose() {
    loadCommand.dispose();
    updateCommand.dispose();
    changeStatusCommand.dispose();
    undoCloseCommand.dispose();
    correctDepartureCommand.dispose();
    setUrgencyCommand.dispose();
    setRevisionCommand.dispose();
    updateDeviceCommand.dispose();
    addPaymentCommand.dispose();
    addContactCommand.dispose();
    super.dispose();
  }
}
