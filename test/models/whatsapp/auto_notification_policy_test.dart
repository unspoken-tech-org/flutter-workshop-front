import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/whatsapp/auto_notification_policy.dart';

import '../../support/fixtures/whatsapp_session_fixture.dart';

void main() {
  NotificationTemplate template({required bool enabled}) =>
      NotificationTemplate(
        key: 'SERVICE_ORDER_CREATED',
        body: 'Olá {cliente}',
        enabled: enabled,
      );

  group('AutoNotificationPolicy', () {
    test('template habilitado e WhatsApp conectado libera o envio', () {
      final policy = AutoNotificationPolicy.from(
        template: template(enabled: true),
        session: buildWhatsAppSession(),
      );

      expect(policy.canNotify, isTrue);
      expect(policy.blockers, isEmpty);
      expect(policy.messages, isEmpty);
    });

    test('template desabilitado bloqueia com aviso de Configurações', () {
      final policy = AutoNotificationPolicy.from(
        template: template(enabled: false),
        session: buildWhatsAppSession(),
      );

      expect(policy.canNotify, isFalse);
      expect(policy.blockers, [AutoNotificationBlocker.templateDisabled]);
      expect(policy.messages, [
        'Envio automático desabilitado. Ative em Configurações → Mensagens.',
      ]);
    });

    test('template ausente conta como desabilitado', () {
      final policy = AutoNotificationPolicy.from(
        template: null,
        session: buildWhatsAppSession(),
      );

      expect(policy.templateEnabled, isFalse);
      expect(policy.messages.single, contains('Configurações → Mensagens'));
    });

    test('sessão caída bloqueia pedindo reconexão', () {
      final policy = AutoNotificationPolicy.from(
        template: template(enabled: true),
        session: buildWhatsAppSession(connected: false),
      );

      expect(policy.canNotify, isFalse);
      expect(policy.sessionDown, isTrue);
      expect(policy.blockers, [AutoNotificationBlocker.whatsAppSessionDown]);
      expect(policy.messages, [
        'A sessão do WhatsApp caiu. Reconecte em Configurações → Mensagens.',
      ]);
    });

    test('FAILED também pede reconexão', () {
      final policy = AutoNotificationPolicy.from(
        template: template(enabled: true),
        session: buildWhatsAppSession(connected: false, status: 'FAILED'),
      );

      expect(policy.blockers, [AutoNotificationBlocker.whatsAppSessionDown]);
      expect(policy.messages.single, contains('Reconecte'));
    });

    test('aguardando QR Code conta como não conectado', () {
      final policy = AutoNotificationPolicy.from(
        template: template(enabled: true),
        session: buildWhatsAppSession(connected: false, status: 'SCAN_QR_CODE'),
      );

      expect(policy.sessionDown, isFalse);
      expect(policy.blockers, [AutoNotificationBlocker.whatsAppDisconnected]);
      expect(policy.messages, [
        'WhatsApp desconectado. Conecte em Configurações → Mensagens.',
      ]);
    });

    test('WhatsApp desabilitado no ambiente conta como desconectado', () {
      final policy = AutoNotificationPolicy.from(
        template: template(enabled: true),
        session: buildWhatsAppSession(
          enabled: false,
          connected: true,
          status: 'DISABLED',
        ),
      );

      expect(policy.whatsAppConnected, isFalse);
      expect(policy.messages.single, contains('WhatsApp desconectado'));
    });

    test('sessão ausente conta como desconectada', () {
      final policy = AutoNotificationPolicy.from(
        template: template(enabled: true),
        session: null,
      );

      expect(policy.whatsAppConnected, isFalse);
      expect(policy.canNotify, isFalse);
    });

    test('as duas falhas geram os dois avisos na ordem', () {
      final policy = AutoNotificationPolicy.from(
        template: template(enabled: false),
        session: buildWhatsAppSession(connected: false),
      );

      expect(policy.blockers, [
        AutoNotificationBlocker.templateDisabled,
        AutoNotificationBlocker.whatsAppSessionDown,
      ]);
      expect(policy.messages, [
        'Envio automático desabilitado. Ative em Configurações → Mensagens.',
        'A sessão do WhatsApp caiu. Reconecte em Configurações → Mensagens.',
      ]);
    });
  });
}
