import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/pages/settings/messages/whatsapp_connection_controller.dart';
import 'package:flutter_workshop_front/pages/settings/messages/widgets/whatsapp_qr_dialog.dart';

import '../../../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../../../support/fixtures/whatsapp_session_fixture.dart';

void main() {
  late FakeWhatsAppSessionRepository repository;
  late WhatsAppConnectionController controller;

  setUp(() {
    repository = FakeWhatsAppSessionRepository(
      statusResult: Ok(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusScanQrCode,
        ),
      ),
    );
    controller = WhatsAppConnectionController(
      repository: repository,
      pollInterval: const Duration(hours: 1),
    );
  });

  tearDown(() => controller.dispose());

  group('polling do QR Code', () {
    test('falha no QR Code fica em pollError e some no sucesso', () async {
      repository.onQrCode = () async => const Err(NetworkFailure());
      controller.startPolling();
      await pumpEventQueue();

      expect(controller.pollError, isA<NetworkFailure>());

      repository.onQrCode = null;
      await controller.retryPoll();

      expect(controller.pollError, isNull);
      expect(controller.qrCode, isNotNull);
      controller.stopPolling();
    });

    test('falha no status fica em pollError; connect() limpa', () async {
      repository.onStatus = () async => const Err(NetworkFailure());
      controller.startPolling();
      await pumpEventQueue();

      expect(controller.pollError, isNotNull);
      expect(repository.qrCodeCalls, 0);

      await controller.connect();
      expect(controller.pollError, isNull);
      expect(controller.qrCode, isNull);
      controller.stopPolling();
    });

    test('não busca QR Code se o polling parou durante o status', () async {
      repository.onStatus = () async {
        controller.stopPolling();
        return repository.statusResult;
      };
      controller.startPolling();
      await pumpEventQueue();

      expect(repository.qrCodeCalls, 0);
    });
  });

  testWidgets('erro no polling mostra callout com tentar novamente', (
    tester,
  ) async {
    repository.onQrCode = () async => const Err(NetworkFailure());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WhatsAppQrDialog(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.qr.pollError'),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);

    repository.onQrCode = null;
    await tester.tap(
      find.bySemanticsIdentifier('settings.messages.whatsapp.qr.pollRetry'),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.qr.pollError'),
      findsNothing,
    );
    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.qr.image'),
      findsOneWidget,
    );
  });
}
