import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/label_scan/label_scan_result.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/camera_orientation.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/fake_label_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_image_processor.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_flow.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_telemetry.dart';
import 'package:flutter_workshop_front/repositories/label_scan/label_scan_repository.dart';

import '../../../support/widget_test_harness.dart';

const _scanId = '6f1c0000-0000-4000-8000-000000000001';

class _FakeRepo extends Fake implements LabelScanRepository {
  _FakeRepo(this.responses);

  final List<Result<LabelScanResult>> responses;
  final List<Uint8List> sent = [];
  final List<Uint8List> samples = [];
  Result<LabelScanSampleSaved> sampleResult = const Ok(
    LabelScanSampleSaved(scanId: _scanId),
  );

  @override
  Future<Result<LabelScanResult>> scan({
    required int customerId,
    required Uint8List bytes,
    required String mediaType,
  }) async {
    sent.add(bytes);
    return responses.removeAt(0);
  }

  @override
  Future<Result<LabelScanSampleSaved>> saveSample({
    required String scanId,
    required Uint8List bytes,
    required String mediaType,
  }) async {
    samples.add(Uint8List.fromList(bytes));
    return sampleResult;
  }
}

/// Simula o Android: `flutter_image_compress` devolve bytes de platform
/// channel que não aceitam escrita.
class _UnmodifiableProcessor implements LabelImageProcessor {
  const _UnmodifiableProcessor();

  @override
  Future<LabelCapture> process(LabelCropRequest request) async => LabelCapture(
    bytes: Uint8List.fromList(request.original).asUnmodifiableView(),
    mediaType: 'image/jpeg',
  );
}

class _NoopOrientation implements CameraOrientation {
  @override
  Future<void> allowLandscape() async {}
  @override
  Future<void> lockPortrait() async {}
}

class _Telemetry extends LabelScanTelemetry {
  final records = <LabelScanTelemetryRecord>[];
  @override
  void emit(LabelScanTelemetryRecord record) => records.add(record);
}

LabelScanCandidate _candidate(
  int id, {
  bool disposed = false,
  int? openOrder,
}) => LabelScanCandidate(
  id: id,
  code: 'AP-$id',
  typeName: 'aspirador',
  brandName: 'electrolux',
  modelName: 'erg22',
  disposed: disposed,
  hasOpenOrder: openOrder != null,
  openOrderId: openOrder,
);

LabelScanResult _ok({
  ExistingDeviceMatchType match = ExistingDeviceMatchType.none,
  List<LabelScanCandidate> candidates = const [],
}) => LabelScanResult(
  scanId: _scanId,
  extracted: const LabelScanExtracted(
    brand: LabelScanField(value: 'Electrolux', confidence: 0.9),
    serialNumber: LabelScanField(value: '32201158', confidence: 0.95),
  ),
  existingDevice: LabelScanExistingDevice(match: match, candidates: candidates),
);

void main() {
  late _FakeRepo repo;
  late _Telemetry telemetry;
  LabelScanOutcome? outcome;
  var finished = false;
  final attached = <int>[];
  var attachOk = true;

  Future<void> pumpHost(
    WidgetTester tester, {
    Size size = const Size(400, 800),
    TextScaler? textScaler,
    LabelImageProcessor processor = const FakeLabelImageProcessor(),
  }) async {
    outcome = null;
    finished = false;
    attached.clear();
    final flow = LabelScanFlow(
      LabelScanSetup(
        repository: repo,
        cameraFactory: () => FakeLabelCamera(fixture: 'FULL'),
        permissionGate: const GrantedCameraPermissionGate(),
        processor: processor,
        telemetry: telemetry,
        fakeCamera: true,
        orientation: _NoopOrientation(),
      ),
    );
    await pumpAppWidget(
      tester,
      surfaceSize: size,
      textScaler: textScaler,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              outcome = await flow.run(
                context,
                customerId: 15,
                attach: (c, _) async {
                  attached.add(c.id);
                  return attachOk;
                },
              );
              finished = true;
            },
            child: const Text('go'),
          ),
        ),
      ),
    );
  }

  Future<void> shoot(WidgetTester tester) async {
    await tester.tap(find.bySemanticsIdentifier('labelCamera.shutter'));
    await tester.pumpAndSettle();
  }

  Future<void> startAndShoot(WidgetTester tester) async {
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await shoot(tester);
  }

  setUp(() {
    telemetry = _Telemetry();
    attachOk = true;
  });

  testWidgets('BLURRY com opt-in: salva foto e "Preencher manualmente" '
      'descarta a leitura e zera os bytes', (tester) async {
    repo = _FakeRepo([
      const Ok(
        LabelScanResult(
          scanId: _scanId,
          qualityIssue: LabelScanQualityIssue.blurry,
          sampleOptInAvailable: true,
        ),
      ),
    ]);
    await pumpHost(tester);
    await startAndShoot(tester);

    expect(find.text('A foto saiu tremida'), findsOneWidget);
    expect(
      find.text('Salvar esta foto para melhorar a leitura?'),
      findsOneWidget,
    );
    await tester.tap(find.bySemanticsIdentifier('labelScan.saveSample'));
    await tester.pumpAndSettle();
    expect(find.text('Foto salva para análise. Obrigado!'), findsOneWidget);
    expect(
      utf8.decode(repo.samples.single, allowMalformed: true),
      contains('WORKSHOP_LABEL_FIXTURE:FULL'),
    );

    await tester.tap(find.bySemanticsIdentifier('labelScan.fillManually'));
    await tester.pumpAndSettle();
    expect(finished, isTrue);
    expect(outcome, isA<LabelScanDiscarded>());
    expect(repo.sent.single.every((b) => b == 0), isTrue);
    // Telemetria só com dados técnicos.
    for (final r in telemetry.records) {
      expect(r.toLogLine(), isNot(contains('Electrolux')));
    }
  });

  testWidgets('erro 409 no opt-in mostra aviso não bloqueante', (tester) async {
    repo =
        _FakeRepo([
            const Ok(
              LabelScanResult(scanId: _scanId, sampleOptInAvailable: true),
            ),
          ])
          ..sampleResult = const Err(
            ConflictFailure(
              message: 'x',
              code: 'label-scan.sample-not-eligible',
              statusCode: 409,
            ),
          );
    await pumpHost(tester);
    await startAndShoot(tester);
    expect(find.text('Não foi possível ler a etiqueta'), findsWidgets);
    await tester.tap(find.bySemanticsIdentifier('labelScan.saveSample'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('labelScan.sampleError'), findsOneWidget);
    expect(find.bySemanticsIdentifier('labelScan.retakePhoto'), findsOneWidget);
  });

  testWidgets('vazio sem opt-in: sem card; "Tirar outra foto" refaz e '
      'preenche', (tester) async {
    repo = _FakeRepo([const Ok(LabelScanResult(scanId: _scanId)), Ok(_ok())]);
    await pumpHost(tester);
    await startAndShoot(tester);
    expect(find.bySemanticsIdentifier('labelScan.sampleOptIn'), findsNothing);
    await tester.tap(find.bySemanticsIdentifier('labelScan.retakePhoto'));
    await tester.pumpAndSettle();
    await shoot(tester);
    expect(outcome, isA<LabelScanFill>());
    expect(repo.sent, hasLength(2));
  });

  testWidgets('bytes imutáveis (Android): run retorna LabelScanFill sem '
      'lançar', (tester) async {
    repo = _FakeRepo([Ok(_ok())]);
    await pumpHost(tester, processor: const _UnmodifiableProcessor());
    await startAndShoot(tester);

    expect(tester.takeException(), isNull);
    expect(finished, isTrue);
    expect(outcome, isA<LabelScanFill>());
    expect(() => repo.sent.single.fillRange(0, 1, 0), throwsUnsupportedError);
  });

  testWidgets('bytes imutáveis com opt-in de amostra: whenComplete não '
      'gera erro assíncrono', (tester) async {
    repo = _FakeRepo([
      const Ok(LabelScanResult(scanId: _scanId, sampleOptInAvailable: true)),
    ]);
    await pumpHost(tester, processor: const _UnmodifiableProcessor());
    await startAndShoot(tester);
    await tester.tap(find.bySemanticsIdentifier('labelScan.saveSample'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('labelScan.fillManually'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(repo.samples, hasLength(1));
    expect(outcome, isA<LabelScanDiscarded>());
  });

  testWidgets('429 só permite preencher manualmente', (tester) async {
    repo = _FakeRepo([
      const Err(RateLimitedFailure(retryAfter: Duration(hours: 3))),
    ]);
    await pumpHost(tester);
    await startAndShoot(tester);
    expect(find.bySemanticsIdentifier('labelScan.retakePhoto'), findsNothing);
    await tester.tap(find.bySemanticsIdentifier('labelScan.fillManually'));
    await tester.pumpAndSettle();
    expect(outcome, isA<LabelScanDiscarded>());
  });

  for (final failure in const <AppFailure>[
    NetworkFailure(),
    ServerFailure(message: 'x', statusCode: 503),
  ]) {
    testWidgets('"Tentar de novo" (${failure.runtimeType}) reenvia a mesma '
        'captura sem reabrir a câmera', (tester) async {
      repo = _FakeRepo([Err(failure), Ok(_ok())]);
      await pumpHost(tester);
      await startAndShoot(tester);
      expect(find.text('Tentar de novo'), findsOneWidget);
      await tester.tap(find.bySemanticsIdentifier('labelScan.retakePhoto'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('labelCamera.shutter'), findsNothing);
      expect(finished, isTrue);
      expect(outcome, isA<LabelScanFill>());
      expect(repo.sent, hasLength(2));
      expect(identical(repo.sent[0], repo.sent[1]), isTrue);
      final events = telemetry.records.map((r) => r.event).toList();
      expect(events, contains(LabelScanEvent.sendRetried));
      expect(events, isNot(contains(LabelScanEvent.retakePhoto)));
      expect(
        events.where((e) => e == LabelScanEvent.cameraOpened),
        hasLength(1),
      );
      expect(repo.sent.first.every((b) => b == 0), isTrue);
    });
  }

  testWidgets('SERIAL: "Usar este aparelho" leva customerDeviceId + scanId', (
    tester,
  ) async {
    repo = _FakeRepo([
      Ok(
        _ok(match: ExistingDeviceMatchType.serial, candidates: [_candidate(7)]),
      ),
    ]);
    await pumpHost(tester);
    await startAndShoot(tester);
    expect(find.text('Etiqueta corresponde ao aparelho AP-7'), findsOneWidget);
    await tester.tap(find.bySemanticsIdentifier('labelScan.useExistingDevice'));
    await tester.pumpAndSettle();
    final use = outcome! as LabelScanUseExisting;
    expect(use.customerDeviceId, 7);
    expect(use.labelScanId, _scanId);
  });

  testWidgets('SERIAL: "Não é este" segue para o formulário preenchido', (
    tester,
  ) async {
    repo = _FakeRepo([
      Ok(
        _ok(match: ExistingDeviceMatchType.serial, candidates: [_candidate(7)]),
      ),
    ]);
    await pumpHost(tester);
    await startAndShoot(tester);
    await tester.tap(find.bySemanticsIdentifier('labelScan.notThisDevice'));
    await tester.pumpAndSettle();
    expect((outcome! as LabelScanFill).result.scanId, _scanId);
  });

  testWidgets('MODEL_WITHOUT_SERIAL: bloqueados desabilitados; falha do PATCH '
      'mantém diálogo; sucesso consome', (tester) async {
    repo = _FakeRepo([
      Ok(
        _ok(
          match: ExistingDeviceMatchType.modelWithoutSerial,
          candidates: [
            _candidate(1, disposed: true),
            _candidate(2, openOrder: 99),
            _candidate(3),
          ],
        ),
      ),
    ]);
    await pumpHost(tester);
    await startAndShoot(tester);
    expect(find.text('Descartado'), findsOneWidget);
    expect(find.text('Na oficina (OS #99)'), findsOneWidget);

    await tester.tap(find.bySemanticsIdentifier('labelScan.candidate.1'));
    await tester.tap(find.bySemanticsIdentifier('labelScan.candidate.2'));
    await tester.pumpAndSettle();
    expect(attached, isEmpty);

    attachOk = false;
    await tester.tap(find.bySemanticsIdentifier('labelScan.candidate.3'));
    await tester.pumpAndSettle();
    expect(attached, [3]);
    expect(
      find.bySemanticsIdentifier('labelScan.noneOfCandidates'),
      findsOneWidget,
    );

    attachOk = true;
    await tester.tap(find.bySemanticsIdentifier('labelScan.candidate.3'));
    await tester.pumpAndSettle();
    expect((outcome! as LabelScanPatchedExisting).customerDeviceId, 3);
  });

  testWidgets('MODEL_WITHOUT_SERIAL: "Nenhum, é outro aparelho" preenche', (
    tester,
  ) async {
    repo = _FakeRepo([
      Ok(
        _ok(
          match: ExistingDeviceMatchType.modelWithoutSerial,
          candidates: [_candidate(3)],
        ),
      ),
    ]);
    await pumpHost(tester);
    await startAndShoot(tester);
    await tester.tap(find.bySemanticsIdentifier('labelScan.noneOfCandidates'));
    await tester.pumpAndSettle();
    expect(outcome, isA<LabelScanFill>());
    expect(attached, isEmpty);
  });

  for (final entry in <String, Widget Function()>{
    'qualidade + opt-in': () => LabelScanUnreadableDialog(
      result: const LabelScanResult(
        scanId: _scanId,
        qualityIssue: LabelScanQualityIssue.cutOff,
        sampleOptInAvailable: true,
      ),
      onSaveSample: () async => null,
      onDeclineSample: () {},
    ),
    'erro': () => LabelScanErrorDialog(
      error: LabelScanError.from(const NetworkFailure()),
    ),
    'SERIAL': () =>
        LabelScanSerialMatchDialog(candidate: _candidate(7, openOrder: 12345)),
    'candidatos': () => LabelScanCandidatesDialog(
      candidates: [
        _candidate(1, openOrder: 12345),
        _candidate(2, disposed: true),
        _candidate(3),
      ],
      onSelect: (_) async => true,
    ),
  }.entries) {
    testWidgets('360px com texto 2.0 sem overflow: ${entry.key}', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        surfaceSize: const Size(360, 740),
        textScaler: const TextScaler.linear(2),
        Scaffold(body: Center(child: entry.value())),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
