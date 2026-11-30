import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';

class CustomerDeviceDetail {
  const CustomerDeviceDetail({
    required this.id,
    required this.code,
    required this.customerId,
    required this.customerName,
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
    this.warrantyUntil,
    this.inWarranty,
    required this.disposed,
    required this.hasOpenOrder,
    this.openOrderId,
    required this.duplicateCandidateIds,
    required this.orders,
  });

  final int id;
  final String code;
  final int customerId;
  final String customerName;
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
  final DateTime? warrantyUntil;
  final bool? inWarranty;
  final bool disposed;
  final bool hasOpenOrder;
  final int? openOrderId;
  final List<int> duplicateCandidateIds;
  final List<CustomerDeviceOrderSummary> orders;

  String get displayName => '$typeName $brandName $modelName'.trim();

  factory CustomerDeviceDetail.fromJson(Map<String, dynamic> json) {
    return CustomerDeviceDetail(
      id: (json['id'] as num).toInt(),
      code: json['code'] as String? ?? 'AP-${json['id']}',
      customerId: (json['customerId'] as num).toInt(),
      customerName: json['customerName'] as String? ?? '',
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
      orders: (json['orders'] as List<dynamic>? ?? const [])
          .map(
            (e) =>
                CustomerDeviceOrderSummary.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}
