import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:equatable/equatable.dart';

const Object _unset = Object();

class InputCustomer extends Equatable {
  final String? name;
  final String? email;
  final String? cpf;
  final String? gender;
  final List<InputCustomerPhone> phones;

  const InputCustomer({
    this.name,
    this.email,
    this.cpf,
    this.gender,
    this.phones = const [],
  });

  factory InputCustomer.empty() => const InputCustomer();

  /// `gender` aceita `null` explícito para limpar o valor (CNPJ não tem sexo);
  /// omitir o parâmetro mantém o atual.
  InputCustomer copyWith({
    String? name,
    String? email,
    String? cpf,
    Object? gender = _unset,
    List<InputCustomerPhone>? phones,
  }) => InputCustomer(
    name: name ?? this.name,
    email: email ?? this.email,
    cpf: cpf ?? this.cpf,
    gender: identical(gender, _unset) ? this.gender : gender as String?,
    phones: phones ?? this.phones,
  );

  /// O sexo só existe para pessoa física: sem valor, a chave não é enviada.
  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'cpf': cpf,
    if (gender != null && gender!.isNotEmpty) 'gender': gender,
    'phones': phones.map((phone) => phone.toJson()).toList(),
  };

  @override
  List<Object?> get props => [name, email, cpf, gender, phones];
}

class InputCustomerPhone {
  final int? id;
  final String number;
  final String? name;
  final bool isPrimary;

  InputCustomerPhone({
    this.id,
    required String number,
    this.name,
    this.isPrimary = false,
  }) : number = BrFormat.digitsOnly(number);

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'number': number,
    if (name != null) 'name': name,
    'isPrimary': isPrimary,
  };
}
