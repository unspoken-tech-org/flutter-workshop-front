import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/whatsapp/whatsapp_link.dart';

void main() {
  group('WhatsAppLink.normalizePhone', () {
    test('adiciona o DDI 55 a números nacionais de 10 e 11 dígitos', () {
      expect(WhatsAppLink.normalizePhone('11999998888'), '5511999998888');
      expect(WhatsAppLink.normalizePhone('1133334444'), '551133334444');
    });

    test('remove pontuação antes de montar o número', () {
      expect(WhatsAppLink.normalizePhone('(11) 99999-8888'), '5511999998888');
      expect(WhatsAppLink.normalizePhone('11 3333.4444'), '551133334444');
    });

    test('mantém números que já trazem o DDI 55', () {
      expect(
        WhatsAppLink.normalizePhone('+55 (11) 99999-8888'),
        '5511999998888',
      );
      expect(WhatsAppLink.normalizePhone('551133334444'), '551133334444');
    });

    test('rejeita números sem forma reconhecível', () {
      expect(WhatsAppLink.normalizePhone(null), isNull);
      expect(WhatsAppLink.normalizePhone(''), isNull);
      expect(WhatsAppLink.normalizePhone('   '), isNull);
      expect(WhatsAppLink.normalizePhone('999999'), isNull);
      expect(WhatsAppLink.normalizePhone('123456789012345'), isNull);
    });
  });

  group('WhatsAppLink.buildUri', () {
    test('monta o link wa.me com DDI e dígitos', () {
      expect(
        WhatsAppLink.buildUri('(11) 99999-8888').toString(),
        'https://wa.me/5511999998888',
      );
    });

    test('inclui a mensagem url-encoded em ?text=', () {
      expect(
        WhatsAppLink.buildUri(
          '11999998888',
          text: 'Olá Maria, OS #10 & pronta!',
        ).toString(),
        'https://wa.me/5511999998888?text=Ol%C3%A1%20Maria%2C%20OS%20%2310%20%26%20pronta!',
      );
    });

    test('ignora mensagem vazia', () {
      expect(
        WhatsAppLink.buildUri('11999998888', text: '  ').toString(),
        'https://wa.me/5511999998888',
      );
    });

    test('devolve null quando o telefone é inválido', () {
      expect(WhatsAppLink.buildUri(null), isNull);
      expect(WhatsAppLink.buildUri('123'), isNull);
    });
  });
}
