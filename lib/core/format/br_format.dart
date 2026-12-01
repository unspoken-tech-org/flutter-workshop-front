import 'package:intl/intl.dart';

/// Fonte única dos formatos brasileiros (data, telefone, CPF/CNPJ) e de
/// `digitsOnly`. Dinheiro fica em `Money` (`toBrCurrency`, `tryParseBr`).
abstract final class BrFormat {
  static final DateFormat _date = DateFormat('dd/MM/yyyy');
  static final RegExp _nonDigits = RegExp(r'\D');
  static final RegExp _nonDocumentCharacters = RegExp(r'[^0-9A-Z]');

  /// `dd/MM/yyyy`.
  static String date(DateTime value) => _date.format(value);

  /// Lê `dd/MM/yyyy`; lança [FormatException] se o texto não for uma data.
  static DateTime parseDate(String text) => _date.parse(text);

  /// Lê `dd/MM/yyyy` rejeitando datas impossíveis (ex.: 31/02); `null` se
  /// inválida.
  static DateTime? tryParseDate(String text) => _date.tryParseStrict(text);

  /// Só os dígitos de [input]; vazio se `null`.
  static String digitsOnly(String? input) =>
      (input ?? '').replaceAll(_nonDigits, '');

  /// `(11) 91234-5678` ou `(11) 1234-5678`; devolve [input] se não tiver 10 ou
  /// 11 dígitos e `''` se for `null`.
  static String phone(String? input) {
    if (input == null) return '';
    final digits = digitsOnly(input);
    if (digits.length == 11) {
      return '(${digits.substring(0, 2)}) ${digits.substring(2, 7)}-${digits.substring(7)}';
    }
    if (digits.length == 10) {
      return '(${digits.substring(0, 2)}) ${digits.substring(2, 6)}-${digits.substring(6)}';
    }
    return input;
  }

  /// `123.456.789-09` (CPF) ou `12.ABC.345/01DE-35` (CNPJ); devolve [input]
  /// como veio quando não tem a forma de nenhum dos dois e `''` se for `null`.
  static String document(String? input) {
    if (input == null) return '';
    final normalized = normalizeDocument(input);
    if (normalized.length == 11 && _isOnlyDigits(normalized)) {
      return '${normalized.substring(0, 3)}.${normalized.substring(3, 6)}.'
          '${normalized.substring(6, 9)}-${normalized.substring(9)}';
    }
    if (_hasCnpjShape(normalized)) {
      return '${normalized.substring(0, 2)}.${normalized.substring(2, 5)}.'
          '${normalized.substring(5, 8)}/${normalized.substring(8, 12)}-'
          '${normalized.substring(12)}';
    }
    return input;
  }

  /// Normaliza um CPF/CNPJ como a API grava: maiúsculas e só `[0-9A-Z]`.
  /// Exemplo: `12.abc.345/01de-35` vira `12ABC34501DE35`; `null` vira `''`.
  static String normalizeDocument(String? input) =>
      (input ?? '').toUpperCase().replaceAll(_nonDocumentCharacters, '');

  static bool _hasCnpjShape(String normalized) {
    if (normalized.length != 14) return false;
    for (var i = 0; i < 12; i++) {
      final codeUnit = normalized.codeUnitAt(i);
      final isUpperAlphanumeric =
          (codeUnit >= 0x30 && codeUnit <= 0x39) ||
          (codeUnit >= 0x41 && codeUnit <= 0x5A);
      if (!isUpperAlphanumeric) return false;
    }
    return _isDigit(normalized.codeUnitAt(12)) &&
        _isDigit(normalized.codeUnitAt(13));
  }

  static bool _isOnlyDigits(String value) {
    for (final codeUnit in value.codeUnits) {
      if (!_isDigit(codeUnit)) return false;
    }
    return true;
  }

  static bool _isDigit(int codeUnit) => codeUnit >= 0x30 && codeUnit <= 0x39;
}
