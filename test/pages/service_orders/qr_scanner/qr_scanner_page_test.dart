import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/camera_permission_gate.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/qr_scanner_page.dart';
import 'package:go_router/go_router.dart';

import '../../../support/fakes/fake_qr_scanner.dart';
import '../../../support/widget_test_harness.dart';

const _invalidMessage = 'QR não é de uma OS do Workshop';

/// Lista falsa que abre o leitor e guarda o resultado.
class _Launcher extends StatelessWidget {
  const _Launcher({required this.results});

  final List<QrScannerResult?> results;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () async =>
              results.add(await WsNavigator.pushQrScanner(context)),
          child: const Text('abrir leitor'),
        ),
      ),
    );
  }
}

class _Harness {
  _Harness(this.gate);

  final FakeCameraPermissionGate gate;
  final cameras = <FakeQrCamera>[];
  final results = <QrScannerResult?>[];

  /// Endereços com que o detalhe foi montado (um por página).
  final detailUris = <Uri>{};

  late final GoRouter router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => _Launcher(results: results),
      ),
      GoRoute(
        path: '/service-orders/scan-qr',
        name: QrScannerPage.route,
        builder: (_, _) => QrScannerPage(
          cameraFactory: () {
            final camera = FakeQrCamera();
            cameras.add(camera);
            return camera;
          },
          permissionGate: gate,
        ),
      ),
      GoRoute(
        path: '/service-orders/:id',
        name: ServiceOrderDetailsPage.route,
        builder: (_, state) {
          detailUris.add(state.uri);
          return Scaffold(body: Text('detalhe ${state.pathParameters['id']}'));
        },
      ),
    ],
  );

  FakeQrCamera get camera => cameras.single;

  Uri get location => detailUris.single;

  int get stackDepth =>
      router.routerDelegate.currentConfiguration.matches.length;

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    TextScaler? textScaler,
  }) async {
    configureDesktopTestViewport(tester, size: size);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: WsTheme.light(disablePageTransitions: true),
        routerConfig: router,
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
      ),
    );
    await tester.tap(find.text('abrir leitor'));
    await tester.pumpAndSettle();
  }
}

Future<void> _setLifecycle(
  WidgetTester tester,
  List<AppLifecycleState> states,
) async {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
    await tester.pumpAndSettle();
  }
}

void main() {
  group('com permissão', () {
    testWidgets('mostra câmera, mira, dica e as três ações', (tester) async {
      final h = _Harness(FakeCameraPermissionGate());
      await h.open(tester);

      expect(find.text('Ler QR'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('fakeQrCamera.preview')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Aponte para o QR da OS no computador.'),
        findsOneWidget,
      );
      expect(find.bySemanticsIdentifier('qrScanner.torch'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('qrScanner.typeNumber'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('qrScanner.searchManually'),
        findsOneWidget,
      );
      expect(h.gate.requestCalls, 0);
    });

    testWidgets('QR inválido mostra a mensagem e continua lendo', (
      tester,
    ) async {
      final h = _Harness(FakeCameraPermissionGate());
      await h.open(tester);

      h.camera.emit('https://example.com/os/1');
      await tester.pumpAndSettle();
      h.camera.emit('workshop://os/0');
      await tester.pumpAndSettle();

      expect(find.text(_invalidMessage), findsOneWidget);
      expect(find.text('Ler QR'), findsOneWidget);
      expect(h.detailUris, isEmpty);
      expect(h.camera.stopCalls, 0);

      h.camera.emit('workshop://os/77');
      await tester.pumpAndSettle();
      expect(find.text('detalhe 77'), findsOneWidget);
    });

    testWidgets(
      'QR válido lido várias vezes abre o detalhe uma vez, na seção Fotos',
      (tester) async {
        final h = _Harness(FakeCameraPermissionGate());
        await h.open(tester);
        final camera = h.camera;

        camera
          ..emit(' workshop://os/123 ')
          ..emit('workshop://os/123')
          ..emit('workshop://os/456');
        await tester.pumpAndSettle();

        expect(find.text('detalhe 123'), findsOneWidget);
        expect(h.location.path, '/service-orders/123');
        expect(h.location.queryParameters, {'section': 'photos'});
        // O leitor foi trocado pelo detalhe: lista + detalhe.
        expect(h.stackDepth, 2);
        expect(camera.stopCalls, greaterThanOrEqualTo(1));
        expect(camera.disposed, isTrue);
        expect(h.cameras, hasLength(1));
      },
    );

    testWidgets('aviso de QR inválido some sozinho depois de alguns segundos', (
      tester,
    ) async {
      final h = _Harness(FakeCameraPermissionGate());
      await h.open(tester);

      h.camera.emit('lixo');
      await tester.pump();
      expect(find.text(_invalidMessage), findsOneWidget);

      await tester.pump(invalidQrMessageDuration - const Duration(seconds: 1));
      h.camera.emit('outro lixo');
      await tester.pump(const Duration(seconds: 2));
      // Nova leitura inválida reinicia o prazo.
      expect(find.text(_invalidMessage), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text(_invalidMessage), findsNothing);
      expect(find.text('Ler QR'), findsOneWidget);
    });

    testWidgets('câmera ainda ligando: voltar ao app não deixa erro solto', (
      tester,
    ) async {
      final h = _Harness(FakeCameraPermissionGate());
      await h.open(tester);
      h.camera.starting = true;

      await _setLifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);

      expect(tester.takeException(), isNull);
      expect(h.camera.stopCalls, 1);
      expect(h.camera.startCalls, 1);
      expect(
        find.byKey(const ValueKey('fakeQrCamera.preview')),
        findsOneWidget,
      );

      // Ao terminar de ligar, a leitura segue normal.
      h.camera.starting = false;
      h.camera.emit('workshop://os/5');
      await tester.pumpAndSettle();
      expect(find.text('detalhe 5'), findsOneWidget);
    });

    testWidgets('lanterna liga e desliga', (tester) async {
      final h = _Harness(FakeCameraPermissionGate());
      await h.open(tester);

      expect(find.byIcon(Icons.flash_off), findsOneWidget);
      await tester.tap(find.bySemanticsIdentifier('qrScanner.torch'));
      await tester.pumpAndSettle();
      expect(h.camera.torchOn.value, isTrue);
      expect(find.byIcon(Icons.flash_on), findsOneWidget);
    });

    testWidgets('app em segundo plano para a câmera e a volta religa', (
      tester,
    ) async {
      final h = _Harness(FakeCameraPermissionGate());
      await h.open(tester);

      await _setLifecycle(tester, [AppLifecycleState.inactive]);
      expect(h.camera.stopCalls, 1);
      await _setLifecycle(tester, [AppLifecycleState.resumed]);
      expect(h.camera.startCalls, 1);
    });
  });

  group('Digitar número', () {
    testWidgets('valida dígitos e abre o detalhe na seção Fotos', (
      tester,
    ) async {
      final h = _Harness(FakeCameraPermissionGate());
      await h.open(tester);

      await tester.tap(find.bySemanticsIdentifier('qrScanner.typeNumber'));
      await tester.pumpAndSettle();
      final input = find.bySemanticsIdentifier('qrScanner.numberDialog.input');
      final open = find.bySemanticsIdentifier('qrScanner.numberDialog.open');

      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.text('Informe o número da OS'), findsOneWidget);

      await tester.enterText(
        find.descendant(of: input, matching: find.byType(EditableText)),
        'ab-',
      );
      await tester.pumpAndSettle();
      expect(find.text('ab-'), findsNothing);

      await tester.enterText(
        find.descendant(of: input, matching: find.byType(EditableText)),
        '0',
      );
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.text('Número de OS inválido'), findsOneWidget);

      // Leitura com o diálogo aberto fica em pausa.
      h.camera.emit('workshop://os/9');
      await tester.pumpAndSettle();
      expect(find.text('detalhe 9'), findsNothing);

      await tester.enterText(
        find.descendant(of: input, matching: find.byType(EditableText)),
        '45',
      );
      await tester.tap(open);
      await tester.pumpAndSettle();

      expect(find.text('detalhe 45'), findsOneWidget);
      expect(h.location.queryParameters, {'section': 'photos'});
    });

    testWidgets('cancelar volta a ler', (tester) async {
      final h = _Harness(FakeCameraPermissionGate());
      await h.open(tester);

      await tester.tap(find.bySemanticsIdentifier('qrScanner.typeNumber'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('qrScanner.numberDialog.cancel'),
      );
      await tester.pumpAndSettle();

      h.camera.emit('workshop://os/8');
      await tester.pumpAndSettle();
      expect(find.text('detalhe 8'), findsOneWidget);
    });
  });

  testWidgets('Buscar manualmente volta para a lista com o pedido de busca', (
    tester,
  ) async {
    final h = _Harness(FakeCameraPermissionGate());
    await h.open(tester);
    final camera = h.camera;

    await tester.tap(find.bySemanticsIdentifier('qrScanner.searchManually'));
    await tester.pumpAndSettle();

    expect(find.text('abrir leitor'), findsOneWidget);
    expect(h.results, [QrScannerResult.manualSearch]);
    expect(camera.disposed, isTrue);
  });

  group('sem permissão', () {
    testWidgets(
      'negada: pede uma vez, mostra o motivo, configurações e tentar de novo',
      (tester) async {
        final h = _Harness(
          FakeCameraPermissionGate(status: CameraPermissionStatus.denied),
        );
        await h.open(tester);

        expect(h.gate.requestCalls, 1);
        expect(find.text('Sem acesso à câmera'), findsOneWidget);
        expect(
          find.textContaining('O app precisa da câmera para ler o QR da OS'),
          findsOneWidget,
        );
        expect(h.cameras, isEmpty);
        expect(
          find.bySemanticsIdentifier('qrScanner.retryPermission'),
          findsOneWidget,
        );

        await tester.tap(find.bySemanticsIdentifier('qrScanner.openSettings'));
        await tester.pumpAndSettle();
        expect(h.gate.openSettingsCalls, 1);

        await tester.tap(
          find.bySemanticsIdentifier('qrScanner.deniedSearchManually'),
        );
        await tester.pumpAndSettle();
        expect(h.results, [QrScannerResult.manualSearch]);
      },
    );

    testWidgets('negada de vez: só configurações, sem pedir de novo', (
      tester,
    ) async {
      final h = _Harness(
        FakeCameraPermissionGate(
          status: CameraPermissionStatus.permanentlyDenied,
        ),
      );
      await h.open(tester);

      expect(h.gate.requestCalls, 0);
      expect(
        find.bySemanticsIdentifier('qrScanner.openSettings'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('qrScanner.retryPermission'),
        findsNothing,
      );
    });

    testWidgets('Permitir câmera pede de novo e abre a câmera se liberada', (
      tester,
    ) async {
      final gate = FakeCameraPermissionGate(
        status: CameraPermissionStatus.denied,
      );
      final h = _Harness(gate);
      await h.open(tester);

      gate.requestResult = CameraPermissionStatus.granted;
      await tester.tap(find.bySemanticsIdentifier('qrScanner.retryPermission'));
      await tester.pumpAndSettle();

      expect(gate.requestCalls, 2);
      expect(
        find.byKey(const ValueKey('fakeQrCamera.preview')),
        findsOneWidget,
      );
    });

    testWidgets('liberada nas configurações: ao voltar ao app, abre a câmera', (
      tester,
    ) async {
      final gate = FakeCameraPermissionGate(
        status: CameraPermissionStatus.permanentlyDenied,
      );
      final h = _Harness(gate);
      await h.open(tester);
      expect(h.cameras, isEmpty);

      gate.status = CameraPermissionStatus.granted;
      await _setLifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);

      expect(
        find.byKey(const ValueKey('fakeQrCamera.preview')),
        findsOneWidget,
      );
      expect(find.text('Sem acesso à câmera'), findsNothing);
      expect(gate.requestCalls, 0);
    });
  });

  group('layout mobile (WORKS-137)', () {
    testWidgets(
      'rodapé com os três botões em uma única linha e mira de 230px em 390x844',
      (tester) async {
        for (final scale in const [1.0, 1.3]) {
          final h = _Harness(FakeCameraPermissionGate());
          await h.open(tester, textScaler: TextScaler.linear(scale));

          final torch = tester.getRect(
            find.bySemanticsIdentifier('qrScanner.torch'),
          );
          final typeNumber = tester.getRect(
            find.bySemanticsIdentifier('qrScanner.typeNumber'),
          );
          final searchManually = tester.getRect(
            find.bySemanticsIdentifier('qrScanner.searchManually'),
          );
          expect(typeNumber.center.dy, closeTo(torch.center.dy, 1));
          expect(searchManually.center.dy, closeTo(torch.center.dy, 1));
          expect(torch.right, lessThanOrEqualTo(typeNumber.left));
          expect(typeNumber.right, lessThanOrEqualTo(searchManually.left));
          for (final rect in [torch, typeNumber, searchManually]) {
            expect(rect.left, greaterThanOrEqualTo(0));
            expect(rect.right, lessThanOrEqualTo(390));
            expect(rect.bottom, lessThanOrEqualTo(844));
            expect(rect.height, greaterThanOrEqualTo(44));
          }
          expect(
            find.textContaining('Aponte para o QR da OS no computador.'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull, reason: 'scale $scale');

          h.camera.emit('lixo');
          await tester.pump();
          expect(
            find.bySemanticsIdentifier('qrScanner.invalidMessage'),
            findsOneWidget,
          );
          expect(find.text(_invalidMessage), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'pill scale $scale');
          await tester.pump(
            invalidQrMessageDuration + const Duration(seconds: 1),
          );
          // Recria o harness limpo para a próxima escala.
          await tester.pumpWidget(const SizedBox());
        }
      },
    );

    testWidgets(
      '"Abrir OS pelo número" abre bottom sheet, aceita só dígitos e sobe com o teclado',
      (tester) async {
        final h = _Harness(FakeCameraPermissionGate());
        await h.open(tester, textScaler: const TextScaler.linear(1.3));

        await tester.tap(find.bySemanticsIdentifier('qrScanner.typeNumber'));
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        expect(find.text('Abrir OS pelo número'), findsOneWidget);
        final sheetRect = tester.getRect(find.byType(BottomSheet));
        expect(sheetRect.width, closeTo(390, 0.5));
        expect(sheetRect.bottom, closeTo(844, 0.5));

        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final input = find.bySemanticsIdentifier(
          'qrScanner.numberDialog.input',
        );
        final editable = find.descendant(
          of: input,
          matching: find.byType(EditableText),
        );
        final open = find.bySemanticsIdentifier('qrScanner.numberDialog.open');
        final cancel = find.bySemanticsIdentifier(
          'qrScanner.numberDialog.cancel',
        );
        expect(open, findsOneWidget);
        expect(cancel, findsOneWidget);
        for (final finder in [input, open, cancel]) {
          final rect = tester.getRect(finder);
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(390));
          expect(rect.bottom, lessThanOrEqualTo(844 - 300 + 0.5));
        }

        await tester.enterText(editable, 'abc-12');
        await tester.pump();
        expect(tester.widget<EditableText>(editable).controller.text, '12');

        await tester.enterText(editable, '0');
        await tester.tap(open);
        await tester.pumpAndSettle();
        expect(find.text('Número de OS inválido'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.enterText(editable, '45');
        await tester.tap(open);
        await tester.pumpAndSettle();
        expect(find.text('detalhe 45'), findsOneWidget);
        expect(h.location.queryParameters, {'section': 'photos'});
      },
    );

    testWidgets(
      'sem acesso à câmera em 390x844 com fonte 1.3x: card branco, ações e zero overflow',
      (tester) async {
        for (final (status, canRetry) in const [
          (CameraPermissionStatus.denied, true),
          (CameraPermissionStatus.permanentlyDenied, false),
        ]) {
          final h = _Harness(FakeCameraPermissionGate(status: status));
          await h.open(tester, textScaler: const TextScaler.linear(1.3));

          expect(find.text('Sem acesso à câmera'), findsOneWidget);
          expect(
            find.bySemanticsIdentifier('qrScanner.permissionDenied'),
            findsOneWidget,
          );
          expect(
            find.bySemanticsIdentifier('qrScanner.openSettings'),
            findsOneWidget,
          );
          expect(
            find.bySemanticsIdentifier('qrScanner.deniedSearchManually'),
            findsOneWidget,
          );
          expect(
            find.bySemanticsIdentifier('qrScanner.retryPermission'),
            canRetry ? findsOneWidget : findsNothing,
          );
          for (final id in [
            'qrScanner.openSettings',
            'qrScanner.deniedSearchManually',
            if (canRetry) 'qrScanner.retryPermission',
          ]) {
            final rect = tester.getRect(find.bySemanticsIdentifier(id));
            expect(rect.left, greaterThanOrEqualTo(0), reason: id);
            expect(rect.right, lessThanOrEqualTo(390), reason: id);
            expect(rect.bottom, lessThanOrEqualTo(844), reason: id);
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        }
      },
    );
  });
}
