import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_placeholder.dart';

void main() {
  group('NotificationPlaceholder', () {
    test('expõe tokens e dados de exemplo de todos os placeholders', () {
      expect(
        NotificationPlaceholder.values.map((placeholder) => placeholder.token),
        ['{cliente}', '{os}', '{aparelho}', '{valor}', '{saldo}'],
      );
      expect(NotificationPlaceholder.sampleValues, {
        'cliente': 'Maria Silva',
        'os': '1042',
        'aparelho': 'Micro-ondas Brastemp',
        'valor': r'R$ 180,00',
        'saldo': r'R$ 130,00',
      });
    });
  });

  group('renderNotificationTemplatePreview', () {
    test('troca todos os placeholders pelos dados de exemplo', () {
      final rendered = renderNotificationTemplatePreview(
        'Olá {cliente}, a OS #{os} do {aparelho} deu {valor} '
        '(saldo {saldo}).',
      );

      expect(
        rendered,
        'Olá Maria Silva, a OS #1042 do Micro-ondas Brastemp deu R\$ 180,00 '
        '(saldo R\$ 130,00).',
      );
    });

    test('mantém placeholders desconhecidos visíveis', () {
      expect(
        renderNotificationTemplatePreview('Olá {cliente} {telefone}'),
        'Olá Maria Silva {telefone}',
      );
    });

    test('texto vazio continua vazio', () {
      expect(renderNotificationTemplatePreview(''), '');
    });
  });
}
