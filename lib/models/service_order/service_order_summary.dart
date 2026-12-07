import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

class ServiceOrderSummary {
  const ServiceOrderSummary({
    required this.id,
    required this.code,
    required this.customerDeviceId,
    required this.customerDeviceCode,
    required this.customerId,
    required this.customerName,
    required this.type,
    required this.brand,
    required this.model,
    this.label,
    this.serialNumber,
    required this.status,
    required this.problem,
    this.budgetFee = Money.zero,
    this.serviceValue = Money.zero,
    required this.urgency,
    required this.revision,
    this.technicianId,
    this.technicianName,
    required this.entryDate,
    this.departureDate,
    this.warrantyDays,
    this.warrantyUntil,
    required this.inWarranty,
  });

  final int id;
  final String code;
  final int customerDeviceId;
  final String customerDeviceCode;
  final int customerId;
  final String customerName;
  final String type;
  final String brand;
  final String model;
  final String? label;
  final String? serialNumber;
  final StatusEnum status;
  final String problem;
  final Money budgetFee;
  final Money serviceValue;
  final bool urgency;
  final bool revision;
  final int? technicianId;
  final String? technicianName;
  final DateTime entryDate;
  final DateTime? departureDate;
  final int? warrantyDays;
  final DateTime? warrantyUntil;
  final bool inWarranty;

  String get displayDeviceName => '$type $brand $model'.trim();

  Money get totalValue => serviceValue + budgetFee;

  factory ServiceOrderSummary.fromJson(Map<String, dynamic> json) {
    return ServiceOrderSummary(
      id: (json['id'] as num).toInt(),
      code: json['code'] as String? ?? 'OS-${json['id']}',
      customerDeviceId: (json['customerDeviceId'] as num).toInt(),
      customerDeviceCode:
          json['customerDeviceCode'] as String? ??
          'AP-${json['customerDeviceId']}',
      customerId: (json['customerId'] as num).toInt(),
      customerName: json['customerName'] as String? ?? '',
      type: json['type'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      model: json['model'] as String? ?? '',
      label: json['label'] as String?,
      serialNumber: json['serialNumber'] as String?,
      status: StatusEnum.fromDbName(json['status'] as String?),
      problem: json['problem'] as String? ?? '',
      budgetFee: json['budgetFee'] != null
          ? Money.fromJson(json['budgetFee'])
          : Money.zero,
      serviceValue: json['serviceValue'] != null
          ? Money.fromJson(json['serviceValue'])
          : Money.zero,
      urgency: json['urgency'] as bool? ?? false,
      revision: json['revision'] as bool? ?? false,
      technicianId: (json['technicianId'] as num?)?.toInt(),
      technicianName: json['technicianName'] as String?,
      entryDate: DateTime.parse(json['entryDate'] as String),
      departureDate: json['departureDate'] != null
          ? DateTime.parse(json['departureDate'] as String)
          : null,
      warrantyDays: (json['warrantyDays'] as num?)?.toInt(),
      warrantyUntil: json['warrantyUntil'] != null
          ? DateTime.parse(json['warrantyUntil'] as String)
          : null,
      inWarranty: json['inWarranty'] as bool? ?? false,
    );
  }
}
