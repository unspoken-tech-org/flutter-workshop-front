import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

class CustomerDeviceColor {
  const CustomerDeviceColor({required this.id, required this.name});

  final int id;
  final String name;

  factory CustomerDeviceColor.fromJson(Map<String, dynamic> json) {
    return CustomerDeviceColor(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
    );
  }
}

class CustomerDeviceOrderSummary {
  const CustomerDeviceOrderSummary({
    required this.id,
    required this.status,
    required this.entryDate,
    this.departureDate,
    this.closedAt,
    required this.problem,
    this.observation,
    this.budget,
    required this.budgetFee,
    required this.serviceValue,
    required this.revision,
    required this.urgency,
    this.originOrderId,
    this.warrantyDays,
    this.warrantyUntil,
    this.inWarranty,
    this.technicianName,
  });

  final int id;
  final StatusEnum status;
  final DateTime entryDate;
  final DateTime? departureDate;
  final DateTime? closedAt;
  final String problem;
  final String? observation;
  final String? budget;
  final Money budgetFee;
  final Money serviceValue;
  final bool revision;
  final bool urgency;
  final int? originOrderId;
  final int? warrantyDays;
  final DateTime? warrantyUntil;
  final bool? inWarranty;
  final String? technicianName;

  String get code => 'OS-$id';

  factory CustomerDeviceOrderSummary.fromJson(Map<String, dynamic> json) {
    return CustomerDeviceOrderSummary(
      id: (json['id'] as num).toInt(),
      status: StatusEnum.fromDbName(json['status'] as String?),
      entryDate: DateTime.parse(json['entryDate'] as String),
      departureDate: json['departureDate'] != null
          ? DateTime.parse(json['departureDate'] as String)
          : null,
      closedAt: json['closedAt'] != null
          ? DateTime.parse(json['closedAt'] as String)
          : null,
      problem: json['problem'] as String? ?? '',
      observation: json['observation'] as String?,
      budget: json['budget'] as String?,
      budgetFee: json['budgetFee'] != null
          ? Money.fromJson(json['budgetFee'])
          : Money.zero,
      serviceValue: json['serviceValue'] != null
          ? Money.fromJson(json['serviceValue'])
          : Money.zero,
      revision: json['revision'] as bool? ?? false,
      urgency: json['urgency'] as bool? ?? false,
      originOrderId: (json['originOrderId'] as num?)?.toInt(),
      warrantyDays: (json['warrantyDays'] as num?)?.toInt(),
      warrantyUntil: json['warrantyUntil'] != null
          ? DateTime.parse(json['warrantyUntil'] as String)
          : null,
      inWarranty: json['inWarranty'] as bool?,
      technicianName: json['technicianName'] as String?,
    );
  }
}

class CustomerDeviceSummary {
  const CustomerDeviceSummary({
    required this.id,
    required this.code,
    required this.customerId,
    required this.typeId,
    required this.typeName,
    required this.brandId,
    required this.brandName,
    required this.modelId,
    required this.modelName,
    required this.colors,
    this.label,
    this.serialNumber,
    this.physicalNotes,
    required this.orderCount,
    this.lastOrder,
    this.warrantyUntil,
    this.inWarranty,
    required this.disposed,
    required this.hasOpenOrder,
    this.openOrderId,
    required this.duplicateCandidateIds,
  });

  final int id;
  final String code;
  final int customerId;
  final int typeId;
  final String typeName;
  final int brandId;
  final String brandName;
  final int modelId;
  final String modelName;
  final List<CustomerDeviceColor> colors;
  final String? label;
  final String? serialNumber;
  final String? physicalNotes;
  final int orderCount;
  final CustomerDeviceOrderSummary? lastOrder;
  final DateTime? warrantyUntil;
  final bool? inWarranty;
  final bool disposed;
  final bool hasOpenOrder;
  final int? openOrderId;
  final List<int> duplicateCandidateIds;

  String get displayName =>
      '$typeName $brandName $modelName'.trim().capitalizeAllWords;

  factory CustomerDeviceSummary.fromJson(Map<String, dynamic> json) {
    return CustomerDeviceSummary(
      id: (json['id'] as num).toInt(),
      code: json['code'] as String? ?? 'AP-${json['id']}',
      customerId: (json['customerId'] as num).toInt(),
      typeId: (json['typeId'] as num).toInt(),
      typeName: json['typeName'] as String? ?? '',
      brandId: (json['brandId'] as num).toInt(),
      brandName: json['brandName'] as String? ?? '',
      modelId: (json['modelId'] as num).toInt(),
      modelName: json['modelName'] as String? ?? '',
      colors: (json['colors'] as List<dynamic>? ?? const [])
          .map((e) => CustomerDeviceColor.fromJson(e as Map<String, dynamic>))
          .toList(),
      label: json['label'] as String?,
      serialNumber: json['serialNumber'] as String?,
      physicalNotes: json['physicalNotes'] as String?,
      orderCount: (json['orderCount'] as num?)?.toInt() ?? 0,
      lastOrder: json['lastOrder'] != null
          ? CustomerDeviceOrderSummary.fromJson(
              json['lastOrder'] as Map<String, dynamic>,
            )
          : null,
      warrantyUntil: json['warrantyUntil'] != null
          ? DateTime.parse(json['warrantyUntil'] as String)
          : null,
      inWarranty: json['inWarranty'] as bool?,
      disposed: json['disposed'] as bool? ?? false,
      hasOpenOrder: json['hasOpenOrder'] as bool? ?? false,
      openOrderId: (json['openOrderId'] as num?)?.toInt(),
      duplicateCandidateIds:
          (json['duplicateCandidateIds'] as List<dynamic>? ?? const [])
              .map((e) => (e as num).toInt())
              .toList(),
    );
  }
}
