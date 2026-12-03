import 'package:flutter_workshop_front/core/format/br_format.dart';

class CustomerPhones {
  final int id;
  final String number;
  final bool isMain;

  /// Apelido do telefone no cadastro do cliente (ex.: "Esposa", "Trabalho").
  final String? name;

  const CustomerPhones({
    required this.id,
    required this.number,
    required this.isMain,
    this.name,
  });

  /// Rótulo usado na UI: o apelido cadastrado ou o padrão do papel do telefone.
  String get alias {
    final label = (name ?? '').trim();
    if (label.isNotEmpty) return label;
    return isMain ? 'Telefone principal' : 'Telefone secundário';
  }

  String get formattedNumber => BrFormat.phone(number);

  factory CustomerPhones.fromJson(Map<String, dynamic> json) {
    return CustomerPhones(
      id: json['id'] as int,
      number: json['number'] as String,
      isMain: json['main'] as bool? ?? false,
      name: json['name'] as String?,
    );
  }
}
