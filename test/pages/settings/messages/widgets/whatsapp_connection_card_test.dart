import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_qr_code.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/pages/settings/messages/whatsapp_connection_controller.dart';
import 'package:flutter_workshop_front/pages/settings/messages/widgets/whatsapp_connection_card.dart';

import '../../../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../../../support/fixtures/whatsapp_session_fixture.dart';
import '../../../../support/widget_test_harness.dart';

void main() {
  Widget buildCard(WhatsAppConnectionController controller) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: WhatsAppConnectionCard(controller: controller),
        ),
      ),
    );
  }

  testWidgets('mostra status conectado, número e ação de desconectar', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 900));
    final repository = FakeWhatsAppSessionRepository();
    final controller = WhatsAppConnectionController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(buildCard(controller));

    expect(find.text('Conectado'), findsOneWidget);
    expect(find.text('Número conectado: (11) 98765-4321'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
      findsNothing,
    );
    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.disconnect'),
      findsOneWidget,
    );
  });

  testWidgets('desconectar pede confirmação antes de chamar a API', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 900));
    var logoutCalls = 0;
    final repository = FakeWhatsAppSessionRepository(
      onLogout: () async {
        logoutCalls++;
        return Ok(
          buildWhatsAppSession(
            connected: false,
            status: WhatsAppSession.statusStopped,
            phone: null,
          ),
        );
      },
    );
    final controller = WhatsAppConnectionController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(buildCard(controller));

    await tester.tap(
      find.bySemanticsIdentifier('settings.messages.whatsapp.disconnect'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Desconectar o WhatsApp?'), findsOneWidget);

    await tester.tap(
      find.bySemanticsIdentifier(
        'settings.messages.whatsapp.disconnectDialog.cancel',
      ),
    );
    await tester.pumpAndSettle();
    expect(logoutCalls, 0);
    expect(find.text('Conectado'), findsOneWidget);

    await tester.tap(
      find.bySemanticsIdentifier('settings.messages.whatsapp.disconnect'),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.bySemanticsIdentifier(
        'settings.messages.whatsapp.disconnectDialog.confirm',
      ),
    );
    await tester.pumpAndSettle();

    expect(logoutCalls, 1);
    expect(find.text('Desconectado'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.sessionDown'),
      findsNothing,
    );
    expect(find.text('Reconectar WhatsApp'), findsNothing);
    expect(find.text('Conectar WhatsApp'), findsOneWidget);
    expect(
      find.text(
        'Conecte o número que enviará as mensagens automáticas aos clientes.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Os toggles de envio automático dependem desta conexão.'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
      findsOneWidget,
    );
  });

  testWidgets('sessão caída mostra aviso e reconecta pelo QR Code', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 900));
    var startCalls = 0;
    var statusCalls = 0;
    final failed = buildWhatsAppSession(
      connected: false,
      status: WhatsAppSession.statusFailed,
      phone: null,
    );
    final repository = FakeWhatsAppSessionRepository(
      statusResult: Ok(failed),
      onStart: () async {
        startCalls++;
        return Ok(
          buildWhatsAppSession(
            connected: false,
            status: WhatsAppSession.statusScanQrCode,
            phone: null,
          ),
        );
      },
      onStatus: () async {
        statusCalls++;
        return Ok(
          statusCalls == 1
              ? failed
              : buildWhatsAppSession(
                  connected: false,
                  status: WhatsAppSession.statusScanQrCode,
                  phone: null,
                ),
        );
      },
      onQrCode: () async => Ok(buildWhatsAppQrCode()),
    );
    final controller = WhatsAppConnectionController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(buildCard(controller));

    expect(find.text('Sessão do WhatsApp caiu'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.sessionDown'),
      findsOneWidget,
    );
    expect(
      find.text(
        'A conexão falhou e as mensagens automáticas estão paradas. '
        'Reconecte para voltar a enviar.',
      ),
      findsOneWidget,
    );
    expect(find.text('Reconectar WhatsApp'), findsOneWidget);

    await tester.tap(
      find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
    );
    await tester.pumpAndSettle();

    expect(startCalls, 1);
    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.qr.image'),
      findsOneWidget,
    );
  });

  testWidgets('reconectar não abre o QR Code quando a sessão volta conectada', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 900));
    final repository = FakeWhatsAppSessionRepository(
      statusResult: Ok(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusFailed,
          phone: null,
        ),
      ),
      onStart: () async => Ok(buildWhatsAppSession()),
    );
    final controller = WhatsAppConnectionController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(buildCard(controller));

    await tester.tap(
      find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
    );
    await tester.pumpAndSettle();

    expect(repository.startCalls, 1);
    expect(find.text('Conectado'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.qr.dismiss'),
      findsNothing,
    );
  });

  testWidgets('conectar abre o QR Code e fecha sozinho ao conectar', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 900));
    final statuses = <WhatsAppSession>[
      buildWhatsAppSession(
        connected: false,
        status: WhatsAppSession.statusScanQrCode,
        phone: null,
      ),
    ];
    final repository = FakeWhatsAppSessionRepository(
      statusResult: Ok(statuses.last),
      onStart: () async => Ok(statuses.last),
      onStatus: () async => Ok(statuses.last),
      onQrCode: () async => Ok(buildWhatsAppQrCode()),
    );
    final controller = WhatsAppConnectionController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(buildCard(controller));

    await tester.tap(
      find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Conectar WhatsApp'), findsWidgets);
    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.qr.image'),
      findsOneWidget,
    );

    statuses.add(buildWhatsAppSession());
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.qr.image'),
      findsNothing,
    );
    expect(find.text('Conectado'), findsOneWidget);
    expect(controller.isPolling, isFalse);
  });

  testWidgets('ambiente desabilitado explica e bloqueia o botão de conectar', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 900));
    final repository = FakeWhatsAppSessionRepository(
      statusResult: Ok(
        buildWhatsAppSession(
          enabled: false,
          provider: 'noop',
          connected: false,
          status: WhatsAppSession.statusDisabled,
          phone: null,
        ),
      ),
    );
    final controller = WhatsAppConnectionController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(buildCard(controller));

    expect(find.text('Desabilitado no ambiente'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.descendant(
        of: find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('serviço indisponível permite conectar novamente', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 900));
    final repository = FakeWhatsAppSessionRepository(
      statusResult: Ok(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusUnavailable,
          phone: null,
        ),
      ),
    );
    final controller = WhatsAppConnectionController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(buildCard(controller));

    expect(find.text('Serviço indisponível'), findsOneWidget);
    expect(
      find.text(
        'Não foi possível falar com o serviço de WhatsApp. Verifique o '
        'servidor e atualize o status.',
      ),
      findsOneWidget,
    );
    expect(find.text('Conectar WhatsApp'), findsOneWidget);
    expect(
      find.text('Os toggles de envio automático dependem desta conexão.'),
      findsOneWidget,
    );
    final button = tester.widget<FilledButton>(
      find.descendant(
        of: find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('aguardando QR Code explica e reabre a janela do código', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 900));
    var startCalls = 0;
    final waiting = buildWhatsAppSession(
      connected: false,
      status: WhatsAppSession.statusScanQrCode,
      phone: null,
    );
    final repository = FakeWhatsAppSessionRepository(
      statusResult: Ok(waiting),
      onStart: () async {
        startCalls++;
        return Ok(waiting);
      },
      onStatus: () async => Ok(waiting),
      onQrCode: () async => Ok(buildWhatsAppQrCode()),
    );
    final controller = WhatsAppConnectionController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(buildCard(controller));

    expect(find.text('Aguardando QR Code'), findsOneWidget);
    expect(
      find.text(
        'Escaneie o QR Code com o celular da oficina para concluir a conexão.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Os toggles de envio automático dependem desta conexão.'),
      findsOneWidget,
    );

    await tester.tap(
      find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
    );
    await tester.pumpAndSettle();

    expect(startCalls, 1);
    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.qr.image'),
      findsOneWidget,
    );
  });

  testWidgets('QR Code sem imagem mostra progresso e permite fechar', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 900));
    final repository = FakeWhatsAppSessionRepository(
      statusResult: Ok(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusStarting,
          phone: null,
        ),
      ),
      onStart: () async => Ok(
        buildWhatsAppSession(
          connected: false,
          status: WhatsAppSession.statusStarting,
          phone: null,
        ),
      ),
      onQrCode: () async =>
          const Ok(WhatsAppQrCode(status: WhatsAppSession.statusStarting)),
    );
    final controller = WhatsAppConnectionController(repository: repository);
    addTearDown(controller.dispose);
    await controller.load();

    await tester.pumpWidget(buildCard(controller));

    await tester.tap(
      find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Gerando QR Code...'), findsOneWidget);

    await tester.tap(
      find.bySemanticsIdentifier('settings.messages.whatsapp.qr.dismiss'),
    );
    await tester.pumpAndSettle();
    expect(controller.isPolling, isFalse);
  });
}
