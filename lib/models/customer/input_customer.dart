import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:equatable/equatable.dart';

const Object _unset = Object();

/// Limite do backend (`@Size(max = 500)` em `InputCustomerDtoRecord`).
const int customerNotesMaxLength = 500;
const String customerNotesMaxLengthMessage =
    'A observação deve ter no máximo 500 caracteres';

/// Observação vazia vira `null` para não gravar string em branco.
String? normalizeCustomerNotes(String? value) {
  final notes = value?.trim() ?? '';
  return notes.isEmpty ? null : notes;
}

/// Backend recusa observação acima de [customerNotesMaxLength].
String? validateCustomerNotes(String? value) =>
    (value ?? '').length > customerNotesMaxLength
    ? customerNotesMaxLengthMessage
    : null;

class InputCustomer extends Equatable {
  final String? name;
  final String? email;
  final String? cpf;
  final String? gender;
  final String? notes;
  final List<InputCustomerPhone> phones;

  const InputCustomer({
    this.name,
    this.email,
    this.cpf,
    this.gender,
    this.notes,
    this.phones = const [],
  });

  factory InputCustomer.empty() => const InputCustomer();

  /// `gender` e `notes` aceitam `null` explícito para limpar o valor (CNPJ não
  /// tem sexo; observação em branco deixa de existir); omitir o parâmetro
  /// mantém o atual.
  InputCustomer copyWith({
    String? name,
    String? email,
    String? cpf,
    Object? gender = _unset,
    Object? notes = _unset,
    List<InputCustomerPhone>? phones,
  }) => InputCustomer(
    name: name ?? this.name,
    email: email ?? this.email,
    cpf: cpf ?? this.cpf,
    gender: identical(gender, _unset) ? this.gender : gender as String?,
    notes: identical(notes, _unset) ? this.notes : notes as String?,
    phones: phones ?? this.phones,
  );

  /// O sexo só existe para pessoa física: sem valor, a chave não é enviada.
  /// A observação vai sempre (como `null` quando vazia) para o PUT limpar.
  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'cpf': cpf,
    if (gender != null && gender!.isNotEmpty) 'gender': gender,
    'notes': (notes == null || notes!.trim().isEmpty) ? null : notes!.trim(),
    'phones': phones.map((phone) => phone.toJson()).toList(),
  };

  @override
  List<Object?> get props => [name, email, cpf, gender, notes, phones];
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
