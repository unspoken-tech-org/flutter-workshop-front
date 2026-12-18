import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';

class ServiceOrder {
  const ServiceOrder({
    required this.id,
    required this.code,
    required this.status,
    required this.problem,
    this.observation,
    this.budget,
    required this.budgetFee,
    required this.serviceValue,
    required this.budgetFeeCollected,
    required this.urgency,
    required this.revision,
    this.originOrderId,
    this.warrantyDays,
    this.warrantyUntil,
    required this.inWarranty,
    required this.entryDate,
    this.departureDate,
    this.closedAt,
    required this.canUndoClose,
    this.undoCloseUntil,
    this.lastUpdate,
    this.technician,
    required this.accessories,
    required this.customerDevice,
    required this.customer,
    required this.payments,
    required this.customerContacts,
    required this.history,
    required this.otherOrdersOfSameDevice,
    required this.otherCustomerDevices,
    required this.warnings,
    this.originWarrantyUntil,
  });

  final int id;
  final String code;
  final StatusEnum status;
  final String problem;
  final String? observation;
  final String? budget;
  final Money budgetFee;
  final Money serviceValue;
  final bool budgetFeeCollected;
  final bool urgency;
  final bool revision;
  final int? originOrderId;
  final int? warrantyDays;
  final DateTime? warrantyUntil;
  final bool inWarranty;
  final DateTime entryDate;
  final DateTime? departureDate;
  final DateTime? closedAt;
  final bool canUndoClose;
  final DateTime? undoCloseUntil;
  final DateTime? lastUpdate;
  final ServiceOrderTechnician? technician;
  final List<ServiceOrderAccessory> accessories;
  final ServiceOrderCustomerDevice customerDevice;
  final ServiceOrderCustomer customer;
  final List<ServiceOrderPayment> payments;
  final List<ServiceOrderContact> customerContacts;
  final List<ServiceOrderHistoryItem> history;
  final List<ServiceOrderSummary> otherOrdersOfSameDevice;
  final List<ServiceOrderOtherDevice> otherCustomerDevices;
  final List<String> warnings;
  final DateTime? originWarrantyUntil;

  Money get totalPaid =>
      payments.fold(Money.zero, (acc, p) => acc + p.paymentValue);

  Money get totalCharged => serviceValue + budgetFee;

  Money get remainingValue {
    final diff = totalCharged - totalPaid;
    return diff.cents < 0 ? Money.zero : diff;
  }

  bool get hasWarrantyExpiredWarning => warnings.contains('warranty.expired');
  bool get hasWarrantyNoneWarning => warnings.contains('warranty.none');

  factory ServiceOrder.fromJson(Map<String, dynamic> json) {
    return ServiceOrder(
      id: (json['id'] as num).toInt(),
      code: json['code'] as String? ?? 'OS-${json['id']}',
      status: StatusEnum.fromDbName(json['status'] as String?),
      problem: json['problem'] as String? ?? '',
      observation: json['observation'] as String?,
      budget: json['budget'] as String?,
      budgetFee: json['budgetFee'] != null
          ? Money.fromJson(json['budgetFee'])
          : Money.zero,
      serviceValue: json['serviceValue'] != null
          ? Money.fromJson(json['serviceValue'])
          : Money.zero,
      budgetFeeCollected: json['budgetFeeCollected'] as bool? ?? false,
      urgency: json['urgency'] as bool? ?? false,
      revision: json['revision'] as bool? ?? false,
      originOrderId: (json['originOrderId'] as num?)?.toInt(),
      warrantyDays: (json['warrantyDays'] as num?)?.toInt(),
      warrantyUntil: json['warrantyUntil'] != null
          ? DateTime.parse(json['warrantyUntil'] as String)
          : null,
      inWarranty: json['inWarranty'] as bool? ?? false,
      entryDate: DateTime.parse(json['entryDate'] as String),
      departureDate: json['departureDate'] != null
          ? DateTime.parse(json['departureDate'] as String)
          : null,
      closedAt: json['closedAt'] != null
          ? DateTime.parse(json['closedAt'] as String)
          : null,
      canUndoClose: json['canUndoClose'] as bool? ?? false,
      undoCloseUntil: json['undoCloseUntil'] != null
          ? DateTime.parse(json['undoCloseUntil'] as String)
          : null,
      lastUpdate: json['lastUpdate'] != null
          ? DateTime.parse(json['lastUpdate'] as String)
          : null,
      technician: json['technician'] != null
          ? ServiceOrderTechnician.fromJson(
              json['technician'] as Map<String, dynamic>,
            )
          : null,
      accessories: (json['accessories'] as List<dynamic>? ?? const [])
          .map((e) => ServiceOrderAccessory.fromJson(e as Map<String, dynamic>))
          .toList(),
      customerDevice: ServiceOrderCustomerDevice.fromJson(
        json['customerDevice'] as Map<String, dynamic>,
      ),
      customer: ServiceOrderCustomer.fromJson(
        json['customer'] as Map<String, dynamic>,
      ),
      payments: (json['payments'] as List<dynamic>? ?? const [])
          .map((e) => ServiceOrderPayment.fromJson(e as Map<String, dynamic>))
          .toList(),
      customerContacts: (json['customerContacts'] as List<dynamic>? ?? const [])
          .map((e) => ServiceOrderContact.fromJson(e as Map<String, dynamic>))
          .toList(),
      history: (json['history'] as List<dynamic>? ?? const [])
          .map(
            (e) => ServiceOrderHistoryItem.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      otherOrdersOfSameDevice:
          (json['otherOrdersOfSameDevice'] as List<dynamic>? ?? const [])
              .map(
                (e) => ServiceOrderSummary.fromJson(e as Map<String, dynamic>),
              )
              .toList(),
      otherCustomerDevices:
          (json['otherCustomerDevices'] as List<dynamic>? ?? const [])
              .map(
                (e) =>
                    ServiceOrderOtherDevice.fromJson(e as Map<String, dynamic>),
              )
              .toList(),
      warnings: (json['warnings'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      originWarrantyUntil: json['originWarrantyUntil'] != null
          ? DateTime.parse(json['originWarrantyUntil'] as String)
          : null,
    );
  }
}

class ServiceOrderTechnician {
  const ServiceOrderTechnician({required this.id, required this.name});

  final int id;
  final String name;

  factory ServiceOrderTechnician.fromJson(Map<String, dynamic> json) {
    return ServiceOrderTechnician(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
    );
  }
}

class ServiceOrderAccessory {
  const ServiceOrderAccessory({required this.id, required this.name});

  final int id;
  final String name;

  factory ServiceOrderAccessory.fromJson(Map<String, dynamic> json) {
    return ServiceOrderAccessory(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
    );
  }
}

class ServiceOrderCustomerDevice {
  const ServiceOrderCustomerDevice({
    required this.id,
    required this.code,
    required this.type,
    required this.brand,
    required this.model,
    required this.colors,
    this.serialNumber,
    this.label,
    this.physicalNotes,
    this.voltage,
  });

  final int id;
  final String code;
  final String type;
  final String brand;
  final String model;
  final List<String> colors;
  final String? serialNumber;
  final String? label;
  final String? physicalNotes;
  final DeviceVoltage? voltage;

  String get displayName => '$type $brand $model'.trim();

  factory ServiceOrderCustomerDevice.fromJson(Map<String, dynamic> json) {
    return ServiceOrderCustomerDevice(
      id: (json['id'] as num).toInt(),
      code: json['code'] as String? ?? 'AP-${json['id']}',
      type: json['type'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      colors: (json['colors'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      serialNumber: json['serialNumber'] as String?,
      label: json['label'] as String?,
      physicalNotes: json['physicalNotes'] as String?,
      voltage: DeviceVoltage.fromApiValue(json['voltage'] as String?),
    );
  }
}

class ServiceOrderCustomer {
  const ServiceOrderCustomer({
    required this.id,
    required this.name,
    this.cpf,
    this.notes,
    required this.phones,
  });

  final int id;
  final String name;
  final String? cpf;
  final String? notes;
  final List<ServiceOrderCustomerPhone> phones;

  String? get primaryPhone {
    for (final p in phones) {
      if (p.main) return p.number;
    }
    return phones.isNotEmpty ? phones.first.number : null;
  }

  factory ServiceOrderCustomer.fromJson(Map<String, dynamic> json) {
    return ServiceOrderCustomer(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      cpf: json['cpf'] as String?,
      notes: json['notes'] as String?,
      phones: (json['phones'] as List<dynamic>? ?? const [])
          .map(
            (e) =>
                ServiceOrderCustomerPhone.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

class ServiceOrderCustomerPhone {
  const ServiceOrderCustomerPhone({
    required this.id,
    required this.number,
    required this.main,
    this.name,
  });

  final int id;
  final String number;
  final bool main;
  final String? name;

  factory ServiceOrderCustomerPhone.fromJson(Map<String, dynamic> json) {
    return ServiceOrderCustomerPhone(
      id: (json['id'] as num).toInt(),
      number: json['number'] as String? ?? '',
      main: json['main'] as bool? ?? false,
      name: json['name'] as String?,
    );
  }
}

class ServiceOrderPayment {
  const ServiceOrderPayment({
    required this.id,
    required this.paymentDate,
    required this.paymentType,
    required this.paymentValue,
    required this.category,
    this.receivedBy,
  });

  final int id;
  final DateTime paymentDate;
  final String paymentType;
  final Money paymentValue;
  final String category;
  final String? receivedBy;

  factory ServiceOrderPayment.fromJson(Map<String, dynamic> json) {
    return ServiceOrderPayment(
      id: (json['id'] as num).toInt(),
      paymentDate: DateTime.parse(json['paymentDate'] as String),
      paymentType: json['paymentType'] as String? ?? '',
      paymentValue: Money.fromJson(json['paymentValue']),
      category: json['category'] as String? ?? 'SERVICE',
      receivedBy: json['receivedBy'] as String?,
    );
  }
}

class ServiceOrderContact {
  const ServiceOrderContact({
    required this.id,
    this.technicianId,
    this.technicianName,
    this.phone,
    this.phoneLabel,
    this.mainPhone = true,
    this.automated = false,
    this.deliveryStatus = 'MANUAL',
    this.deviceStatus,
    this.type,
    required this.hasMadeContact,
    required this.lastContact,
    this.conversation,
  });

  final int id;
  final int? technicianId;
  final String? technicianName;
  final String? phone;

  /// Apelido do telefone usado (`"Esposa"`, `"Trabalho"`...) ou
  /// `"Telefone principal"`. Ausente nas respostas antigas da API.
  final String? phoneLabel;
  final bool mainPhone;
  final bool automated;
  final String deliveryStatus;
  final String? deviceStatus;
  final String? type;
  final bool hasMadeContact;
  final DateTime lastContact;
  final String? conversation;

  factory ServiceOrderContact.fromJson(Map<String, dynamic> json) {
    return ServiceOrderContact(
      id: (json['id'] as num).toInt(),
      technicianId: (json['technicianId'] as num?)?.toInt(),
      technicianName: json['technicianName'] as String?,
      phone: json['phone'] as String?,
      phoneLabel: json['phoneLabel'] as String?,
      mainPhone: json['mainPhone'] as bool? ?? true,
      automated: json['automated'] as bool? ?? false,
      deliveryStatus: json['deliveryStatus'] as String? ?? 'MANUAL',
      deviceStatus: json['deviceStatus'] as String?,
      type: json['type'] as String?,
      hasMadeContact: json['hasMadeContact'] as bool? ?? false,
      lastContact: DateTime.parse(json['lastContact'] as String),
      conversation: json['conversation'] as String?,
    );
  }
}

class ServiceOrderHistoryItem {
  const ServiceOrderHistoryItem({
    required this.field,
    this.oldValue,
    this.newValue,
    required this.date,
  });

  final String field;
  final String? oldValue;
  final String? newValue;
  final DateTime date;

  factory ServiceOrderHistoryItem.fromJson(Map<String, dynamic> json) {
    return ServiceOrderHistoryItem(
      field: json['field'] as String? ?? '',
      oldValue: json['oldValue'] as String?,
      newValue: json['newValue'] as String?,
      date: DateTime.parse(json['date'] as String),
    );
  }
}

class ServiceOrderOtherDevice {
  const ServiceOrderOtherDevice({
    required this.id,
    required this.code,
    required this.type,
    required this.brand,
    required this.model,
    this.label,
    this.serialNumber,
    this.lastOrderId,
    this.lastOrderStatus,
  });

  final int id;
  final String code;
  final String type;
  final String brand;
  final String model;
  final String? label;
  final String? serialNumber;
  final int? lastOrderId;
  final StatusEnum? lastOrderStatus;

  String get displayName => '$type $brand $model'.trim();

  factory ServiceOrderOtherDevice.fromJson(Map<String, dynamic> json) {
    return ServiceOrderOtherDevice(
      id: (json['id'] as num).toInt(),
      code: json['code'] as String? ?? 'AP-${json['id']}',
      type: json['type'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      label: json['label'] as String?,
      serialNumber: json['serialNumber'] as String?,
      lastOrderId: (json['lastOrderId'] as num?)?.toInt(),
      lastOrderStatus: json['lastOrderStatus'] != null
          ? StatusEnum.fromDbName(json['lastOrderStatus'] as String?)
          : null,
    );
  }
}
