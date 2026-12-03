import 'package:flutter_workshop_front/core/format/br_format.dart';

/// Links de conversa rápida pelo WhatsApp (`wa.me`).
///
/// Os telefones do sistema são gravados só com dígitos e sem DDI. Para abrir a
/// conversa o link precisa do DDI `55` e o `wa.me` só aceita um número — por
/// isso a normalização acontece aqui, em um único lugar testável.
abstract final class WhatsAppLink {
  /// DDI do Brasil, adicionado quando o número ainda não o traz.
  static const String brazilCountryCode = '55';

  /// Base dos links de conversa direta.
  static const String baseUrl = 'https://wa.me';

  /// Só os dígitos do telefone, já com o DDI brasileiro.
  ///
  /// Aceita números nacionais de 10 ou 11 dígitos (DDD + assinante) e números
  /// já prefixados com `55` (12 ou 13 dígitos). Qualquer outro tamanho é
  /// rejeitado: sem isso o `wa.me` abriria uma conversa com um número
  /// truncado, o que é pior do que não oferecer o atalho.
  static String? normalizePhone(String? raw) {
    final digits = BrFormat.digitsOnly(raw);
    if (digits.isEmpty) return null;
    if (digits.length == 10 || digits.length == 11) {
      return '$brazilCountryCode$digits';
    }
    if ((digits.length == 12 || digits.length == 13) &&
        digits.startsWith(brazilCountryCode)) {
      return digits;
    }
    return null;
  }

  /// `https://wa.me/<DDI><DDD><número>` ou `null` quando o telefone não tem
  /// uma forma reconhecível. Com [text], a conversa já abre com a mensagem
  /// preenchida (`?text=<mensagem url-encoded>`).
  static Uri? buildUri(String? raw, {String? text}) {
    final normalized = normalizePhone(raw);
    if (normalized == null) return null;
    final message = text?.trim() ?? '';
    if (message.isEmpty) return Uri.parse('$baseUrl/$normalized');
    return Uri.parse(
      '$baseUrl/$normalized?text=${Uri.encodeComponent(message)}',
    );
  }
}
