import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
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
    required String accessories,
    required int? warrantyDays,
    required Money budgetFee,
    required Money serviceValue,
    required String? technicianName,
    required DateTime entryDate,
  }) {
    if (isClosed) return;
    _data = _data.copyWith(
      accessories: accessories,
      warrantyDays: () => warrantyDays,
      deviceCustomer: _data.deviceCustomer.copyWith(
        problem: problem,
        budget: budget,
        observation: observation,
        budgetFee: budgetFee,
        serviceValue: serviceValue,
        technicianName: technicianName,
        entryDate: entryDate,
        lastUpdate: DateTime.now(),
      ),
    );
    _isEditing = false;
    notifyListeners();
  }

  void updateStatus(StatusEnum status) {
    if (isClosed) return;
    final now = DateTime.now();
    final isClosing = status.isClosed;
    final clearsWarranty =
        status == StatusEnum.notApproved || status == StatusEnum.disposed;
    _data = _data.copyWith(
      warrantyDays: clearsWarranty ? () => null : null,
      undoRemaining: () =>
          status == StatusEnum.delivered ? const Duration(hours: 4) : null,
      deviceCustomer: _data.deviceCustomer.copyWith(
        deviceStatus: status,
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

  void reclassifyRevision({required bool isRevision}) {
    if (isClosed) return;
    final current = _data.deviceCustomer;
    _data = _data.copyWith(
      originOrderId: isRevision ? () => _data.originOrderId : () => null,
      deviceCustomer: current.copyWith(
        revision: isRevision,
        budgetFee: isRevision
            ? Money.zero
            : (current.budgetFee?.isPositive == true
                  ? current.budgetFee
                  : const Money.fromCents(4000)),
        lastUpdate: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void undoClosure() {
    if (!_data.canUndoClosure) return;
    final current = _data.deviceCustomer;
    _data = _data.copyWith(
      undoRemaining: () => null,
      deviceCustomer: DeviceCustomer(
        deviceId: current.deviceId,
        customerId: current.customerId,
        customerName: current.customerName,
        deviceStatus: StatusEnum.inProgress,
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
    notifyListeners();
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
    final updated = _data.deviceCustomer.customerContacts.map((contact) {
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
    notifyListeners();
  }

  void addPayment({
    required PaymentType paymentType,
    required PaymentCategory category,
    required Money amount,
    required DateTime paymentDate,
    required String receivedBy,
  }) {
    if (_data.deviceCustomer.deviceStatus == StatusEnum.disposed) return;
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
}
