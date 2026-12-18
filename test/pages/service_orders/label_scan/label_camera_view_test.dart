import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_camera_view.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_image_processor.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_telemetry.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/camera_permission_gate.dart';

import '../../../support/fakes/fake_label_camera.dart';
import '../../../support/fakes/fake_photo_capture.dart';
import '../../../support/fakes/fake_qr_scanner.dart';
import '../../../support/widget_test_harness.dart';

const _portrait = Size(360, 800);
const _landscape = Size(800, 360);

class _Harness {
  _Harness({
    CameraPermissionStatus permission = CameraPermissionStatus.granted,
    CameraPermissionStatus? requestResult,
    FakeLabelCamera? camera,
    int Function(int, int, PhotoEncoding)? sizeFor,
  }) : gate = FakeCameraPermissionGate(
         status: permission,
         requestResult: requestResult,
       ),
       camera = camera ?? FakeLabelCamera(),
       encoder = FakePhotoImageEncoder(sizeFor: sizeFor);

  final FakeCameraPermissionGate gate;
  final FakeLabelCamera camera;
  final FakePhotoImageEncoder encoder;
  final orientation = FakeCameraOrientation();
  final telemetry = RecordingLabelScanTelemetry();
  final crops = <LabelCropRequest>[];
  final results = <LabelCapture?>[];

  /// Chamadas de orientação vistas no momento em que o chamador recebeu o
  /// resultado.
  final callsAtReturn = <List<String>>[];

  Widget _launcher() => Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () async {
            final result = await LabelCameraView.open(
              context,
              cameraFactory: () => camera,
              permissionGate: gate,
              processor: LabelImageProcessor(
                PhotoCompressor(
                  encoder,
                  profile: PhotoCompressionProfile.labelScan,
                ),
                cropper: (request) async {
                  crops.add(request);
                  return Uint8List(10);
                },
              ),
              telemetry: telemetry,
              orientation: orientation,
            );
            callsAtReturn.add([...orientation.calls]);
            results.add(result);
          },
          child: const Text('abrir câmera'),
        ),
      ),
    ),
  );

  Future<void> open(
    WidgetTester tester, {
    Size size = _portrait,
    TextScaler? textScaler,
  }) async {
    configureDesktopTestViewport(tester, size: size);
    await tester.pumpWidget(
      MaterialApp(
        theme: WsTheme.light(disablePageTransitions: true),
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
        home: _launcher(),
      ),
    );
    await tester.tap(find.text('abrir câmera'));
    await tester.pumpAndSettle();
  }
}

Finder _id(String id) => find.bySemanticsIdentifier('labelCamera.$id');

/// Controle inteiro dentro da tela e acima da barra de navegação.
void _expectInside(WidgetTester tester, Finder finder, Size size, double nav) {
  final rect = tester.getRect(finder);
  expect(rect.left, greaterThanOrEqualTo(0));
  expect(rect.top, greaterThanOrEqualTo(0));
  expect(rect.right, lessThanOrEqualTo(size.width));
  expect(rect.bottom, lessThanOrEqualTo(size.height - nav));
}

void main() {
  group('layout', () {
    testWidgets('retrato 360 px, fonte grande e barra Android: sem overflow', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      simulateAndroidNavigationBar(tester);
      final h = _Harness();
      await h.open(tester, textScaler: const TextScaler.linear(2));

      expect(tester.takeException(), isNull);
      for (final id in [
        'viewfinder',
        'hint',
        'torch',
        'shutter',
        'close',
        'fillManually',
      ]) {
        expect(_id(id), findsOneWidget, reason: id);
      }
      expect(find.text('Enquadre a etiqueta do aparelho'), findsOneWidget);
      expect(find.text('Toque na etiqueta para focar'), findsOneWidget);
      expect(find.text('Lanterna'), findsOneWidget);
      expect(
        tester.getSemantics(_id('shutter')).label,
        'Capturar e ler etiqueta',
      );
      await tester.tap(_id('torch'));
      await tester.pump();
      expect(find.text('Lanterna ligada'), findsOneWidget);
      expect(tester.takeException(), isNull);
      for (final id in ['torch', 'shutter', 'close', 'fillManually']) {
        _expectInside(tester, _id(id), _portrait, 48);
      }
      expect(h.camera.startCalls, 1);
      semantics.dispose();
    });

    testWidgets('paisagem: controles à direita da moldura, sem overflow', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = _Harness();
      await h.open(tester, size: _landscape);

      expect(tester.takeException(), isNull);
      final shutter = tester.getRect(_id('shutter'));
      final frame = labelViewfinderRect(_landscape, EdgeInsets.zero);
      expect(shutter.left, greaterThan(frame.right));
      final closeRect = tester.getRect(_id('close'));
      final viewfinderRect = labelViewfinderRect(_landscape, EdgeInsets.zero);
      expect(closeRect.overlaps(viewfinderRect), isFalse);
      for (final id in ['shutter', 'torch', 'fillManually', 'close']) {
        _expectInside(tester, _id(id), _landscape, 0);
      }
      semantics.dispose();
    });

    for (final size in [_portrait, _landscape]) {
      for (final permission in [
        CameraPermissionStatus.denied,
        CameraPermissionStatus.permanentlyDenied,
      ]) {
        testWidgets('${permission.name} em $size: sem overflow', (
          tester,
        ) async {
          final semantics = tester.ensureSemantics();
          simulateAndroidNavigationBar(tester);
          final h = _Harness(permission: permission);
          await h.open(
            tester,
            size: size,
            textScaler: const TextScaler.linear(1.6),
          );

          expect(tester.takeException(), isNull);
          expect(_id('permissionDenied'), findsOneWidget);
          expect(_id('fillManually'), findsOneWidget);
          semantics.dispose();
        });
      }

      testWidgets('câmera indisponível em $size: sem overflow', (tester) async {
        final semantics = tester.ensureSemantics();
        final h = _Harness(
          camera: FakeLabelCamera(
            startError: const LabelCameraException('camera.no-back'),
          ),
        );
        await h.open(
          tester,
          size: size,
          textScaler: const TextScaler.linear(1.6),
        );

        expect(tester.takeException(), isNull);
        expect(_id('unavailable'), findsOneWidget);
        expect(find.text('Câmera indisponível'), findsOneWidget);
        semantics.dispose();
      });
    }

    test('moldura respeita a proporção e os controles', () {
      final rect = labelViewfinderRect(
        _portrait,
        const EdgeInsets.only(top: 24, bottom: 48),
      );
      expect(rect.width / rect.height, closeTo(labelViewfinderAspect, 0.01));
      expect(
        rect.bottom,
        lessThanOrEqualTo(800 - 48 - labelCameraControlsHeight),
      );
      expect(rect.top, greaterThanOrEqualTo(24 + labelCameraTopBarHeight));
    });
  });

  group('orientação', () {
    testWidgets('libera paisagem ao abrir e restaura antes de fechar', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = _Harness();
      await h.open(tester);
      expect(h.orientation.calls, ['allowLandscape']);

      await tester.tap(_id('close'));
      await tester.pumpAndSettle();

      expect(h.results, [null]);
      expect(h.callsAtReturn.single.skip(1), everyElement('lockPortrait'));
      expect(h.callsAtReturn.single, hasLength(greaterThan(1)));
      semantics.dispose();
    });

    testWidgets('voltar do sistema restaura o retrato', (tester) async {
      final h = _Harness();
      await h.open(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(h.results, [null]);
      expect(h.callsAtReturn.single.last, 'lockPortrait');
    });

    testWidgets('captura com sucesso restaura o retrato e devolve a foto', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = _Harness();
      await h.open(tester);

      await tester.tap(_id('shutter'));
      await tester.pumpAndSettle();

      final result = h.results.single!;
      expect(result.mediaType, 'image/webp');
      expect(result.bytes.length, lessThanOrEqualTo(921600));
      expect(h.callsAtReturn.single.last, 'lockPortrait');
      // O recorte usou a moldura desenhada.
      expect(h.crops.single.previewSize, _portrait);
      expect(
        h.crops.single.viewfinder,
        labelViewfinderRect(_portrait, EdgeInsets.zero),
      );
      expect(h.telemetry.events, contains(LabelScanEvent.captureSucceeded));
      semantics.dispose();
    });

    testWidgets('"Preencher manualmente" no erro restaura o retrato', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = _Harness(
        camera: FakeLabelCamera(
          captureError: const LabelCameraException('camera.capture-failed'),
        ),
      );
      await h.open(tester);
      await tester.tap(_id('shutter'));
      await tester.pumpAndSettle();

      await tester.tap(_id('fillManually'));
      await tester.pumpAndSettle();

      expect(h.results, [null]);
      expect(h.callsAtReturn.single.last, 'lockPortrait');
      expect(h.telemetry.events, contains(LabelScanEvent.fillManually));
      semantics.dispose();
    });

    testWidgets('"Preencher manualmente" na câmera pronta devolve null', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = _Harness();
      await h.open(tester);

      await tester.tap(_id('fillManually'));
      await tester.pumpAndSettle();

      expect(h.results, [null]);
      expect(h.callsAtReturn.single.last, 'lockPortrait');
      expect(h.telemetry.events, contains(LabelScanEvent.fillManually));
      semantics.dispose();
    });

    testWidgets('erro de captura desliga a câmera; tirar outra reabre', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = _Harness(
        camera: FakeLabelCamera(
          captureError: const LabelCameraException('camera.capture-failed'),
        ),
      );
      await h.open(tester);
      await tester.tap(_id('shutter'));
      await tester.pumpAndSettle();

      expect(_id('captureError'), findsOneWidget);
      expect(h.camera.stopCalls, 1);

      await tester.tap(_id('retake'));
      await tester.pumpAndSettle();
      expect(h.camera.startCalls, 2);
      semantics.dispose();
    });

    testWidgets('dispose sem pop também restaura o retrato', (tester) async {
      final h = _Harness();
      await h.open(tester);
      h.orientation.calls.clear();

      await tester.pumpWidget(const SizedBox());

      expect(h.orientation.calls, contains('lockPortrait'));
      expect(h.camera.disposed, isTrue);
    });
  });

  group('shutter', () {
    testWidgets('duplo toque dispara uma única captura', (tester) async {
      final semantics = tester.ensureSemantics();
      final camera = FakeLabelCamera()..captureGate = Completer<void>();
      final h = _Harness(camera: camera);
      await h.open(tester);

      await tester.tap(_id('shutter'));
      await tester.pump();
      await tester.tap(_id('shutter'), warnIfMissed: false);
      await tester.pump();
      expect(camera.captureCalls, 1);

      camera.captureGate!.complete();
      await tester.pumpAndSettle();
      expect(h.results, hasLength(1));
      semantics.dispose();
    });

    testWidgets('sair no meio da captura assenta sem erro', (tester) async {
      final semantics = tester.ensureSemantics();
      final camera = FakeLabelCamera()..captureGate = Completer<void>();
      final h = _Harness(camera: camera);
      await h.open(tester);

      await tester.tap(_id('shutter'));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      camera.captureGate!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(h.results, [null]);
      expect(h.crops, isEmpty);
      semantics.dispose();
    });
  });

  group('estados', () {
    testWidgets('negada: "Permitir câmera" pede de novo e abre a câmera', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = _Harness(
        permission: CameraPermissionStatus.denied,
        requestResult: CameraPermissionStatus.denied,
      );
      await h.open(tester);
      expect(h.telemetry.events, contains(LabelScanEvent.permissionDenied));

      h.gate.requestResult = CameraPermissionStatus.granted;
      await tester.tap(_id('retryPermission'));
      await tester.pumpAndSettle();

      expect(_id('shutter'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('negada de vez: "Abrir configurações"', (tester) async {
      final semantics = tester.ensureSemantics();
      final h = _Harness(permission: CameraPermissionStatus.permanentlyDenied);
      await h.open(tester);

      expect(find.text('Abrir configurações'), findsOneWidget);
      await tester.tap(_id('openSettings'));
      await tester.pumpAndSettle();

      expect(h.gate.openSettingsCalls, 1);
      semantics.dispose();
    });

    testWidgets('indisponível: "Tentar de novo" liga a câmera', (tester) async {
      final semantics = tester.ensureSemantics();
      final camera = FakeLabelCamera(
        startError: const LabelCameraException('camera.no-back'),
      );
      final h = _Harness(camera: camera);
      await h.open(tester);
      expect(h.telemetry.records.last.code, 'camera.no-back');

      camera.startError = null;
      await tester.tap(_id('retryCamera'));
      await tester.pumpAndSettle();

      expect(_id('shutter'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('erro de captura: "Tirar outra foto" volta à câmera', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final camera = FakeLabelCamera(captureError: StateError('boom'));
      final h = _Harness(camera: camera);
      await h.open(tester);

      await tester.tap(_id('shutter'));
      await tester.pumpAndSettle();
      expect(_id('captureError'), findsOneWidget);
      expect(
        find.text('Não foi possível tirar a foto. Tente de novo.'),
        findsOneWidget,
      );

      camera.captureError = null;
      await tester.tap(_id('retake'));
      await tester.pumpAndSettle();
      expect(_id('shutter'), findsOneWidget);
      expect(h.telemetry.events, contains(LabelScanEvent.retakePhoto));
      semantics.dispose();
    });

    testWidgets('foto acima de 900 KiB mostra a mensagem do perfil', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final h = _Harness(sizeFor: (_, _, _) => 921601);
      await h.open(tester);

      await tester.tap(_id('shutter'));
      await tester.pumpAndSettle();

      expect(
        find.text(PhotoCompressionProfile.labelScan.tooLargeMessage),
        findsOneWidget,
      );
      expect(_id('retake'), findsOneWidget);
      expect(h.results, isEmpty);
      expect(h.telemetry.events, contains(LabelScanEvent.compressionFailed));
      semantics.dispose();
    });
  });

  testWidgets('toque foca no ponto normalizado e mostra o indicador', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final h = _Harness();
    await h.open(tester);

    await tester.tapAt(const Offset(180, 400));
    await tester.pump();

    expect(h.camera.focusPoints.single, const Offset(0.5, 0.5));
    expect(_id('focusIndicator'), findsOneWidget);
    await tester.pump(labelFocusIndicatorDuration);
    expect(_id('focusIndicator'), findsNothing);
    semantics.dispose();
  });
}
