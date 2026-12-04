import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/pages/settings/messages/whatsapp_connection_controller.dart';

import '../../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../../support/fixtures/whatsapp_session_fixture.dart';
import '../../../support/ui_message_recorder.dart';

void main() {
  late FakeWhatsAppSessionRepository repository;
  late WhatsAppConnectionController controller;

  setUp(() {
    repository = FakeWhatsAppSessionRepository();
    controller = WhatsAppConnectionController(repository: repository);
  });

  tearDown(() {
    controller.dispose();
  });

  group('load', () {
    test('sessão conectada libera os toggles de envio automático', () async {
      final messages = recordMessages(controller);

      await controller.load();

      expect(controller.isConnected, isTrue);
      expect(controller.canEnableTemplates, isTrue);
      expect(controller.templatesDisabledNotice, isNull);
      expect(controller.session?.statusLabel, 'Conectado');
      expect(messages, isEmpty);
    });

    test('sessão desconectada bloqueia os toggles e pede reconexão', () async {
      repository.statusResult = Ok(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusStopped,
          phone: null,
        ),
      );

      await controller.load();

      expect(controller.isSessionDown, isTrue);
      expect(controller.canEnableTemplates, isFalse);
      expect(
        controller.templatesDisabledNotice,
        contains('A sessão do WhatsApp caiu ou está desconectada'),
      );
    });

    test('sessão FAILED bloqueia os toggles e pede reconexão', () async {
      repository.statusResult = Ok(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusFailed,
          phone: null,
        ),
      );

      await controller.load();

      expect(controller.isSessionDown, isTrue);
      expect(controller.canEnableTemplates, isFalse);
      expect(controller.templatesDisabledNotice, contains('Reconecte'));
    });

    test(
      'ambiente desabilitado bloqueia os toggles com aviso próprio',
      () async {
        repository.statusResult = Ok(
          buildWhatsAppSession(
            enabled: false,
            provider: 'noop',
            connected: false,
            status: WhatsAppSession.statusDisabled,
            phone: null,
          ),
        );

        await controller.load();

        expect(controller.isDisabled, isTrue);
        expect(controller.canEnableTemplates, isFalse);
        expect(
          controller.templatesDisabledNotice,
          contains('desabilitado neste ambiente'),
        );
      },
    );

    test('falha publica erro e mantém os toggles bloqueados', () async {
      repository.onStatus = () async => const Err(NetworkFailure());
      final messages = recordMessages(controller);

      await controller.load();

      expect(controller.hasLoadError, isTrue);
      expect(controller.canEnableTemplates, isFalse);
      expect(messages, [
        isUiError('Não foi possível consultar a conexão do WhatsApp.'),
      ]);
    });
  });

  group('connect', () {
    test('inicia a sessão e reflete o estado aguardando QR Code', () async {
      repository.onStart = () async => Ok(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusScanQrCode,
          phone: null,
        ),
      );

      final started = await controller.connect();

      expect(started, isTrue);
      expect(repository.startCalls, 1);
      expect(controller.isWaitingForQrCode, isTrue);
      expect(controller.canEnableTemplates, isFalse);
      expect(
        controller.templatesDisabledNotice,
        contains('Escaneie o QR Code'),
      );
    });

    test('falha ao iniciar publica erro e não abre o pareamento', () async {
      repository.onStart = () async => const Err(NetworkFailure());
      final messages = recordMessages(controller);

      final started = await controller.connect();

      expect(started, isFalse);
      expect(controller.isConnected, isFalse);
      expect(messages, [isUiError('Não foi possível conectar o WhatsApp.')]);
    });
  });

  group('disconnect', () {
    test('desconecta, limpa o QR e publica sucesso', () async {
      repository.onLogout = () async => Ok(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusStopped,
          phone: null,
        ),
      );
      await controller.load();
      final messages = recordMessages(controller);

      final disconnected = await controller.disconnect();

      expect(disconnected, isTrue);
      expect(repository.logoutCalls, 1);
      expect(controller.isConnected, isFalse);
      expect(controller.qrCode, isNull);
      expect(controller.canEnableTemplates, isFalse);
      expect(messages, [isUiSuccess('WhatsApp desconectado.')]);
    });

    test('falha ao desconectar publica erro e mantém o estado', () async {
      await controller.load();
      repository.onLogout = () async => const Err(NetworkFailure());
      final messages = recordMessages(controller);

      final disconnected = await controller.disconnect();

      expect(disconnected, isFalse);
      expect(controller.isConnected, isTrue);
      expect(messages, [isUiError('Não foi possível desconectar o WhatsApp.')]);
    });
  });
}
