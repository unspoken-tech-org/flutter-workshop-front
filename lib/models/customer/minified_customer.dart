class MinifiedCustomerModel {
  final int customerId;
  final String name;
  final DateTime createdAt;
  final String cpf;
  final String mainPhone;
  final String? email;
  final String gender;
  final String? notes;

  /// Selos de atividade do card (D-15).
  final int devicesCount;
  final int openOrdersCount;
  final DateTime? lastVisitDate;

  MinifiedCustomerModel({
    required this.customerId,
    required this.name,
    required this.createdAt,
    required this.cpf,
    required this.mainPhone,
    required this.email,
    required this.gender,
    this.notes,
    this.devicesCount = 0,
    this.openOrdersCount = 0,
    this.lastVisitDate,
  });

  factory MinifiedCustomerModel.fromJson(Map<String, dynamic> json) {
    return MinifiedCustomerModel(
      customerId: json['id'] as int,
      name: json['name'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      cpf: json['cpf'] as String,
      mainPhone: (json['mainPhone'] as String?) ?? '',
      email: json['email'] as String?,
      gender: (json['gender'] as String?) ?? '',
      notes: json['notes'] as String?,
      devicesCount: (json['devicesCount'] as int?) ?? 0,
      openOrdersCount: (json['openOrdersCount'] as int?) ?? 0,
      lastVisitDate: json['lastVisitDate'] == null
          ? null
          : DateTime.parse(json['lastVisitDate'] as String),
    );
  }
}
