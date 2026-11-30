import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';

class DuplicateCandidateGroup {
  const DuplicateCandidateGroup({
    required this.customerId,
    required this.customerName,
    required this.typeName,
    required this.brandName,
    required this.modelName,
    required this.colors,
    required this.devices,
  });

  final int customerId;
  final String customerName;
  final String typeName;
  final String brandName;
  final String modelName;
  final List<CustomerDeviceColor> colors;
  final List<CustomerDeviceSummary> devices;

  String get displayDeviceName => '$typeName $brandName $modelName'.trim();

  factory DuplicateCandidateGroup.fromJson(Map<String, dynamic> json) {
    return DuplicateCandidateGroup(
      customerId: (json['customerId'] as num).toInt(),
      customerName: json['customerName'] as String? ?? '',
      typeName: json['typeName'] as String? ?? '',
      brandName: json['brandName'] as String? ?? '',
      modelName: json['modelName'] as String? ?? '',
      colors: (json['colors'] as List<dynamic>? ?? const [])
          .map((e) => CustomerDeviceColor.fromJson(e as Map<String, dynamic>))
          .toList(),
      devices: (json['devices'] as List<dynamic>? ?? const [])
          .map((e) => CustomerDeviceSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
