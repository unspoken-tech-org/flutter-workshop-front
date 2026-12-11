/// Conteúdo do QR de uma OS: `workshop://os/{id}`, com `id` inteiro positivo.
///
/// O desktop gera o QR na seção Fotos da OS; o app só aceita esse formato.
abstract final class OsQrPayload {
  static const String scheme = 'workshop';
  static const String host = 'os';

  /// Maior id aceito: evita estouro e números que não são de uma OS.
  static const int _maxDigits = 9;

  static final RegExp _pattern = RegExp(r'^workshop://os/([0-9]{1,9})$');
  static final RegExp _digits = RegExp(r'^[0-9]+$');

  /// Monta o conteúdo do QR da OS [orderId].
  static String encode(int orderId) => '$scheme://$host/$orderId';

  /// Id da OS lida em [raw], ou `null` se o QR não for de uma OS do Workshop.
  /// Espaços nas pontas são ignorados.
  static int? parse(String? raw) {
    if (raw == null) return null;
    final match = _pattern.firstMatch(raw.trim());
    if (match == null) return null;
    return _positive(match.group(1)!);
  }

  /// Número de OS digitado à mão: só dígitos, positivo.
  static int? parseOrderNumber(String? input) {
    final value = input?.trim() ?? '';
    if (value.isEmpty || value.length > _maxDigits) return null;
    if (!_digits.hasMatch(value)) return null;
    return _positive(value);
  }

  static int? _positive(String digits) {
    final id = int.tryParse(digits);
    if (id == null || id <= 0) return null;
    return id;
  }
}
