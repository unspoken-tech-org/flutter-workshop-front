import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_qr_code.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';

import '../../support/fixtures/whatsapp_session_fixture.dart';

void main() {
  group('WhatsAppSession.fromJson', () {
    test('lê o contrato da API e identifica a sessão conectada', () {
      final session = WhatsAppSession.fromJson({
        'enabled': true,
        'provider': 'waha',
        'connected': true,
        'status': 'WORKING',
        'session': 'default',
        'phone': '5511987654321',
      });

      expect(session.enabled, isTrue);
      expect(session.provider, 'waha');
      expect(session.connected, isTrue);
      expect(session.statusLabel, 'Conectado');
      expect(session.formattedPhone, '(11) 98765-4321');
      expect(session.isDisabled, isFalse);
    });

    test('assume desabilitado quando a resposta vem sem campos', () {
      final session = WhatsAppSession.fromJson({});

      expect(session.enabled, isFalse);
      expect(session.provider, 'noop');
      expect(session.connected, isFalse);
      expect(session.isDisabled, isTrue);
      expect(session.statusLabel, 'Desconhecido');
    });

    test('reconhece cada estado exibido na tela', () {
      expect(
        buildWhatsAppSession(
          connected: false,
          status: 'SCAN_QR_CODE',
        ).statusLabel,
        'Aguardando QR Code',
      );
      expect(
        buildWhatsAppSession(connected: false, status: 'STARTING').statusLabel,
        'Conectando...',
      );
      expect(
        buildWhatsAppSession(connected: false, status: 'STOPPED').statusLabel,
        'Desconectado',
      );
      expect(
        buildWhatsAppSession(connected: false, status: 'FAILED').statusLabel,
        'Falha na conexão',
      );
      expect(
        buildWhatsAppSession(
          connected: false,
          status: 'UNAVAILABLE',
        ).statusLabel,
        'Serviço indisponível',
      );
      expect(
        buildWhatsAppSession(
          enabled: false,
          provider: 'noop',
          connected: false,
          status: 'DISABLED',
        ).statusLabel,
        'Desabilitado no ambiente',
      );
    });

    test('não reformata telefone fora do padrão brasileiro', () {
      final session = buildWhatsAppSession(phone: '123');

      expect(session.formattedPhone, '123');
    });
  });

  group('estado da sessão', () {
    test('FAILED e STOPPED indicam sessão caída', () {
      expect(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusFailed,
        ).isSessionDown,
        isTrue,
      );
      expect(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusStopped,
        ).isSessionDown,
        isTrue,
      );
    });

    test('conectada, aguardando QR ou desabilitada não é sessão caída', () {
      expect(buildWhatsAppSession().isSessionDown, isFalse);
      expect(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusScanQrCode,
        ).isSessionDown,
        isFalse,
      );
      expect(
        buildWhatsAppSession(
          enabled: false,
          provider: 'noop',
          connected: false,
          status: WhatsAppSession.statusDisabled,
        ).isSessionDown,
        isFalse,
      );
    });
  });

  group('WhatsAppQrCode', () {
    test('decodifica o PNG em base64', () {
      final qrCode = buildWhatsAppQrCode();

      expect(qrCode.hasImage, isTrue);
      expect(qrCode.imageBytes, isNotEmpty);
    });

    test('ignora base64 inválido e conteúdo vazio', () {
      expect(
        const WhatsAppQrCode(
          status: 'SCAN_QR_CODE',
          qrCodeBase64: 'não-é-base64',
        ).imageBytes,
        isNull,
      );
      expect(const WhatsAppQrCode(status: 'SCAN_QR_CODE').hasImage, isFalse);
    });
  });
}
