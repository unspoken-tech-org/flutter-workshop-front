import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_key.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_update.dart';

void main() {
  group('NotificationTemplate.fromJson', () {
    test('lê chave, textos, toggle e data de atualização', () {
      final template = NotificationTemplate.fromJson({
        'key': 'SERVICE_ORDER_READY',
        'body': 'Olá {cliente}, seu {aparelho} está pronto!',
        'defaultBody': 'Olá {cliente}, seu {aparelho} está pronto!',
        'enabled': false,
        'updatedAt': '2026-12-03T10:15:30',
      });

      expect(template.key, 'SERVICE_ORDER_READY');
      expect(template.body, 'Olá {cliente}, seu {aparelho} está pronto!');
      expect(template.defaultBody, template.body);
      expect(template.enabled, isFalse);
      expect(template.updatedAt, DateTime(2026, 12, 3, 10, 15, 30));
      expect(template.type, NotificationTemplateKey.serviceOrderReady);
      expect(template.title, 'Aparelho pronto');
      expect(template.sortOrder, 1);
    });

    test('aceita corpo sem updatedAt e chave desconhecida', () {
      final template = NotificationTemplate.fromJson({
        'key': 'UNKNOWN',
        'body': 'texto',
        'defaultBody': 'texto',
      });

      expect(template.updatedAt, isNull);
      expect(template.enabled, isTrue);
      expect(template.type, isNull);
      expect(template.title, 'UNKNOWN');
      expect(template.sortOrder, NotificationTemplateKey.values.length);
    });
  });

  group('NotificationTemplateUpdate', () {
    test('serializa apenas os campos informados', () {
      expect(const NotificationTemplateUpdate(body: 'novo').toJson(), {
        'body': 'novo',
      });
      expect(const NotificationTemplateUpdate(enabled: false).toJson(), {
        'enabled': false,
      });
      expect(const NotificationTemplateUpdate.restoreDefault().toJson(), {
        'restoreDefault': true,
      });
      expect(
        const NotificationTemplateUpdate(body: 'novo', enabled: true).toJson(),
        {'body': 'novo', 'enabled': true},
      );
    });

    test('recusa body junto com restoreDefault', () {
      expect(
        () => NotificationTemplateUpdate(body: 'novo', restoreDefault: true),
        throwsA(isA<AssertionError>()),
      );
    });
  });
}
