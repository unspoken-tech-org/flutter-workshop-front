import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/models/customer_device/device_customer.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';

/// Controller local do protótipo da Tela 2 (sem dependência de API).
class OrderDetailsPrototypeController extends ChangeNotifier
    with SafeChangeNotifierMixin {
  OrderScenario _scenario = OrderScenario.openRevision;
  late OrderDetailsPrototypeData _data;
  bool _isEditing = false;

  OrderDetailsPrototypeController({
    OrderScenario initialScenario = OrderScenario.openRevision,
  }) : _scenario = initialScenario,
       _data = OrderDetailsMockFactory.buildScenario(initialScenario);

  /// Construtor auxiliar para testes com estado customizado.
  OrderDetailsPrototypeController.withData(OrderDetailsPrototypeData data)
    : _data = data;

  OrderScenario get scenario => _scenario;
  OrderDetailsPrototypeData get data => _data;
  DeviceCustomer get deviceCustomer => _data.deviceCustomer;
  PhysicalDeviceModel get physicalDevice => _data.physicalDevice;
  bool get isEditing => _isEditing;
  bool get isClosed => _data.deviceCustomer.isClosed;

  void selectScenario(OrderScenario newScenario) {
    _scenario = newScenario;
    _data = OrderDetailsMockFactory.buildScenario(newScenario);
    _isEditing = false;
    notifyListeners();
  }

  void startEditing() {
    if (isClosed) return;
    _isEditing = true;
    notifyListeners();
  }

  void cancelEditing() {
    _isEditing = false;
    notifyListeners();
  }

  void saveOperationalEdits({
    required String problem,
    required String budget,
    required String observation,
    required int? warrantyDays,
    required Money budgetFee,
    required Money serviceValue,
    required String? technicianName,
    required DateTime entryDate,
  }) {
    if (isClosed) return;
    final isRevision = _data.deviceCustomer.revision;
    _data = _data.copyWith(
      warrantyDays: () => warrantyDays,
      deviceCustomer: _data.deviceCustomer.copyWith(
        problem: problem,
        budget: budget,
        observation: observation,
        budgetFee: isRevision ? Money.zero : budgetFee,
        serviceValue: isRevision ? Money.zero : serviceValue,
        technicianName: technicianName,
        entryDate: entryDate,
        lastUpdate: DateTime.now(),
      ),
    );
    _isEditing = false;
    notifyListeners();
  }

  /// A16: atualiza lista de acessórios diretamente (simula PATCH /v1/service-orders/{id}).
  void updateAccessories(List<String> accessories) {
    if (isClosed) return;
    _data = _data.copyWith(
      accessories: List<String>.unmodifiable(accessories),
      deviceCustomer: _data.deviceCustomer.copyWith(lastUpdate: DateTime.now()),
    );
    notifyListeners();
  }

  /// A11 (D-3): corrige a data de saída em OS encerrada (simula PATCH .../departure-date).
  /// Retorna mensagem de erro se fora do intervalo permitido, ou `null` no sucesso.
  String? updateDepartureDate(DateTime newDate) {
    if (!isClosed) {
      return 'Data de saída só pode ser editada em OS encerrada.';
    }
    final entry = _dateOnly(_data.deviceCustomer.entryDate);
    final today = _dateOnly(DateTime.now());
    final candidate = _dateOnly(newDate);

    if (candidate.isBefore(entry)) {
      return 'A data de saída não pode ser anterior à data de entrada.';
    }
    if (candidate.isAfter(today)) {
      return 'A data de saída não pode ser futura.';
    }
    final nextEntry = _data.nextOrderEntryDate;
    if (nextEntry != null && candidate.isAfter(_dateOnly(nextEntry))) {
      return 'A data de saída não pode ser posterior à entrada da próxima OS.';
    }

    final previous = _data.deviceCustomer.departureDate;
    final adjusted = DateTime(
      candidate.year,
      candidate.month,
      candidate.day,
      previous?.hour ?? 12,
      previous?.minute ?? 0,
    );

    _data = _data.copyWith(
      deviceCustomer: _data.deviceCustomer.copyWith(
        departureDate: adjusted,
        lastUpdate: DateTime.now(),
      ),
    );
    notifyListeners();
    return null;
  }

  void updateStatus(StatusEnum status) {
    if (isClosed) return;
    final currentStatus = _data.deviceCustomer.deviceStatus;
    if (status == currentStatus) return;

    final now = DateTime.now();
    final isClosing = status.isClosed;

    int? nextWarrantyDays = _data.warrantyDays;
    int? nextWarrantyBeforeNotApproved = _data.warrantyDaysBeforeNotApproved;
    StatusEnum? nextPreviousStatusBeforeClose = _data.previousStatusBeforeClose;
    int? nextWarrantyBeforeClose = _data.warrantyDaysBeforeClose;

    if (status == StatusEnum.notApproved) {
      // Decisão 2: guarda prazo atual antes de limpar garantia.
      nextWarrantyBeforeNotApproved = _data.warrantyDays;
      nextWarrantyDays = null;
    } else if (currentStatus == StatusEnum.notApproved && !isClosing) {
      // A12 / Decisão 2: saindo de Não aprovado para status aberto, restaura prazo anterior.
      nextWarrantyDays = _data.warrantyDaysBeforeNotApproved ?? 90;
      nextWarrantyBeforeNotApproved = null;
    } else if (status == StatusEnum.disposed) {
      // Decisão 2 & 8 & 13: guarda status e prazo anterior antes de descartar.
      nextPreviousStatusBeforeClose = currentStatus;
      nextWarrantyBeforeClose = currentStatus == StatusEnum.notApproved
          ? null
          : _data.warrantyDays;
      nextWarrantyDays = null;
    } else if (status == StatusEnum.delivered) {
      // Decisão 2 & 8: ao ir direto de Não aprovado -> Entregue, mantém garantia nula.
      nextPreviousStatusBeforeClose = currentStatus;
      nextWarrantyBeforeClose = _data.warrantyDays;
    }

    _data = _data.copyWith(
      warrantyDays: () => nextWarrantyDays,
      warrantyDaysBeforeNotApproved: () => nextWarrantyBeforeNotApproved,
      previousStatusBeforeClose: () => nextPreviousStatusBeforeClose,
      warrantyDaysBeforeClose: () => nextWarrantyBeforeClose,
      undoRemaining: () => isClosing ? const Duration(hours: 4) : null,
      deviceCustomer: _data.deviceCustomer.copyWith(
        deviceStatus: status,
        // A12 / Decisão 7: encerrar zera urgência e mantém revisão intacta.
        hasUrgency: isClosing ? false : _data.deviceCustomer.hasUrgency,
        departureDate: isClosing
            ? (_data.deviceCustomer.departureDate ?? now)
            : _data.deviceCustomer.departureDate,
        lastUpdate: now,
      ),
    );
    if (isClosing) {
      _isEditing = false;
    }
    notifyListeners();
  }

  void toggleUrgency() {
    if (isClosed) return;
    _data = _data.copyWith(
      deviceCustomer: _data.deviceCustomer.copyWith(
        hasUrgency: !_data.deviceCustomer.hasUrgency,
        lastUpdate: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  /// A1, A2, A3, A4, D-4: reclassifica revisão.
  /// Retorna mensagem de erro (ex.: 409 has-payments) ou `null` no sucesso.
  String? reclassifyRevision({required bool isRevision}) {
    if (isClosed) {
      return 'OS encerrada não pode ser alterada.';
    }
    final current = _data.deviceCustomer;
    if (isRevision) {
      if (!_data.hasPreviousDeliveredOrder) {
        return 'Não é possível marcar revisão: este aparelho não possui OS entregue anterior.';
      }
      if (current.payments.isNotEmpty) {
        return 'Remova ou estorne os pagamentos registrados antes de marcar como revisão.';
      }
      _data = _data.copyWith(
        originOrderId: () =>
            _data.originOrderId ?? _data.latestDeliveredOrder?.orderId,
        deviceCustomer: current.copyWith(
          revision: true,
          budgetFee: Money.zero,
          serviceValue: Money.zero,
          lastUpdate: DateTime.now(),
        ),
      );
    } else {
      // A1 / D-4: mantém originOrderId e mantém budgetFee e serviceValue em R$ 0,00.
      _data = _data.copyWith(
        deviceCustomer: current.copyWith(
          revision: false,
          budgetFee: Money.zero,
          serviceValue: Money.zero,
          lastUpdate: DateTime.now(),
        ),
      );
    }
    notifyListeners();
    return null;
  }

  /// A8, A9, A10: desfaz encerramento (Entregue ou Descartado) restaurando
  /// o status anterior e o `warrantyDays` do histórico.
  /// Retorna o status restaurado, ou `null` se não puder desfazer.
  StatusEnum? undoClosure() {
    if (!_data.canUndoClosure) return null;
    final current = _data.deviceCustomer;
    final restoredStatus =
        _data.previousStatusBeforeClose ?? StatusEnum.inProgress;
    final restoredWarranty = current.deviceStatus == StatusEnum.disposed
        ? _data.warrantyDaysBeforeClose
        : _data.warrantyDays;

    _data = _data.copyWith(
      warrantyDays: () => restoredWarranty,
      undoRemaining: () => null,
      previousStatusBeforeClose: () => null,
      warrantyDaysBeforeClose: () => null,
      deviceCustomer: DeviceCustomer(
        deviceId: current.deviceId,
        customerId: current.customerId,
        customerName: current.customerName,
        deviceStatus: restoredStatus,
        brandName: current.brandName,
        modelName: current.modelName,
        typeName: current.typeName,
        technicianId: current.technicianId,
        technicianName: current.technicianName,
        problem: current.problem,
        observation: current.observation,
        budget: current.budget,
        serviceValue: current.serviceValue,
        budgetFee: current.budgetFee,
        hasUrgency: current.hasUrgency,
        revision: current.revision,
        deviceColors: current.deviceColors,
        entryDate: current.entryDate,
        departureDate: null,
        lastUpdate: DateTime.now(),
        customerContacts: current.customerContacts,
        customerPhones: current.customerPhones,
        otherDevices: current.otherDevices,
        payments: current.payments,
      ),
    );
    notifyListeners();
    return restoredStatus;
  }

  void updatePhysicalDevice(PhysicalDeviceModel updated) {
    _data = _data.copyWith(
      physicalDevice: updated,
      deviceCustomer: _data.deviceCustomer.copyWith(
        deviceColors: updated.colors,
        lastUpdate: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void addContact({
    required String type,
    required String technicianName,
    String? phone,
    required StatusEnum deviceStatus,
    required bool hasMadeContact,
    required DateTime lastContact,
    required String conversation,
  }) {
    if (isClosed) return;
    final existing = _data.deviceCustomer.customerContacts;
    final nextId = existing.isEmpty
        ? 1
        : existing.map((c) => c.id).reduce((a, b) => a > b ? a : b) + 1;
    final newContact = CustomerContact(
      id: nextId,
      deviceId: _data.deviceCustomer.deviceId,
      technicianId: _data.deviceCustomer.technicianId ?? 1,
      technicianName: technicianName,
      phone: phone,
      phoneNumber: phone,
      type: type,
      hasMadeContact: hasMadeContact,
      lastContact: lastContact,
      conversation: conversation,
      deviceStatus: deviceStatus,
    );
    _data = _data.copyWith(
      deviceCustomer: _data.deviceCustomer.copyWith(
        customerContacts: [newContact, ...existing],
      ),
    );
    if (deviceStatus != _data.deviceCustomer.deviceStatus) {
      updateStatus(deviceStatus);
    } else {
      notifyListeners();
    }
  }

  void editContact(
    int contactId, {
    required String type,
    required String technicianName,
    String? phone,
    required StatusEnum deviceStatus,
    required bool hasMadeContact,
    required DateTime lastContact,
    required String conversation,
  }) {
    if (isClosed) return;
    final existing = _data.deviceCustomer.customerContacts;
    final isNewest = existing.isNotEmpty && existing.first.id == contactId;
    final updated = existing.map((contact) {
      if (contact.id != contactId) return contact;
      return CustomerContact(
        id: contact.id,
        deviceId: contact.deviceId,
        technicianId: contact.technicianId,
        technicianName: technicianName,
        phone: phone,
        phoneNumber: phone,
        type: type,
        hasMadeContact: hasMadeContact,
        lastContact: lastContact,
        conversation: conversation,
        deviceStatus: deviceStatus,
      );
    }).toList();
    _data = _data.copyWith(
      deviceCustomer: _data.deviceCustomer.copyWith(customerContacts: updated),
    );
    if (isNewest && deviceStatus != _data.deviceCustomer.deviceStatus) {
      updateStatus(deviceStatus);
    } else {
      notifyListeners();
    }
  }

  void addPayment({
    required PaymentType paymentType,
    required PaymentCategory category,
    required Money amount,
    required DateTime paymentDate,
    required String receivedBy,
  }) {
    if (_data.deviceCustomer.deviceStatus == StatusEnum.disposed ||
        _data.deviceCustomer.revision) {
      return;
    }
    final existing = _data.deviceCustomer.payments;
    final nextId = existing.isEmpty
        ? 200
        : existing.map((p) => p.paymentId).reduce((a, b) => a > b ? a : b) + 1;
    final newPayment = CustomerDevicePayment(
      paymentId: nextId,
      paymentDate: paymentDate,
      paymentType: paymentType,
      paymentValue: amount,
      category: category,
      receivedBy: receivedBy,
    );
    _data = _data.copyWith(
      deviceCustomer: _data.deviceCustomer.copyWith(
        payments: [...existing, newPayment],
      ),
    );
    notifyListeners();
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
