enum CustomerLookupMatch {
  device,
  order,
  customer;

  static CustomerLookupMatch fromJson(String? raw) {
    return switch (raw?.toUpperCase()) {
      'DEVICE' => CustomerLookupMatch.device,
      'ORDER' => CustomerLookupMatch.order,
      _ => CustomerLookupMatch.customer,
    };
  }
}

class CustomerLookupItem {
  const CustomerLookupItem({
    required this.customerId,
    required this.name,
    this.cpf,
    this.primaryPhone,
    this.notes,
    required this.matchedBy,
    this.matchedCustomerDeviceId,
    this.matchedServiceOrderId,
  });

  final int customerId;
  final String name;
  final String? cpf;
  final String? primaryPhone;
  final String? notes;
  final CustomerLookupMatch matchedBy;
  final int? matchedCustomerDeviceId;
  final int? matchedServiceOrderId;

  factory CustomerLookupItem.fromJson(Map<String, dynamic> json) {
    return CustomerLookupItem(
      customerId: (json['customerId'] as num).toInt(),
      name: json['name'] as String? ?? '',
      cpf: json['cpf'] as String?,
      primaryPhone: json['primaryPhone'] as String?,
      notes: json['notes'] as String?,
      matchedBy: CustomerLookupMatch.fromJson(json['matchedBy'] as String?),
      matchedCustomerDeviceId: (json['matchedCustomerDeviceId'] as num?)
          ?.toInt(),
      matchedServiceOrderId: (json['matchedServiceOrderId'] as num?)?.toInt(),
    );
  }
}
