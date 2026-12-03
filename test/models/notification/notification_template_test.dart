import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/notification/notification_template.dart';

void main() {
  group('NotificationTemplate.fromJson', () {
    test('lê chave, corpo e flag enabled', () {
      final template = NotificationTemplate.fromJson({
        'key': 'SERVICE_ORDER_READY',
        'body': 'Olá {cliente}',
        'defaultBody': 'Olá {cliente}',
        'enabled': true,
        'updatedAt': '2026-12-03T10:15:30',
      });

      expect(template.key, NotificationTemplateKeys.serviceOrderReady);
      expect(template.body, 'Olá {cliente}');
      expect(template.enabled, isTrue);
    });

    test('trata enabled ausente como desabilitado', () {
      final template = NotificationTemplate.fromJson({
        'key': 'SERVICE_ORDER_CREATED',
        'body': 'x',
      });

      expect(template.enabled, isFalse);
    });
  });

  group('NotificationTemplate.render', () {
    const variables = NotificationTemplateVariables(
      customer: 'Maria Silva',
      order: '1001',
      device: 'Televisor Samsung UN50',
      amount: Money.fromCents(123456),
      balance: Money.fromCents(3000),
    );

    test('substitui todos os placeholders suportados como a API', () {
      const template = NotificationTemplate(
        key: NotificationTemplateKeys.serviceOrderReady,
        body:
            'Olá {cliente}, seu {aparelho} (OS #{os}) está pronto! '
            'Valor: {valor}. Saldo: {saldo}.',
        enabled: true,
      );

      expect(
        template.render(variables),
        'Olá Maria Silva, seu Televisor Samsung UN50 (OS #1001) está pronto! '
        'Valor: R\$ 1.234,56. Saldo: R\$ 30,00.',
      );
    });

    test('mantém placeholders desconhecidos intactos', () {
      expect(variables.applyTo('Oi {clientee}'), 'Oi {clientee}');
    });

    test('descreve o aparelho ignorando partes vazias', () {
      expect(
        NotificationTemplateVariables.describeDevice('Celular', '', 'A10'),
        'Celular A10',
      );
      expect(
        NotificationTemplateVariables.describeDevice(null, ' ', null),
        'aparelho',
      );
    });
  });
}
