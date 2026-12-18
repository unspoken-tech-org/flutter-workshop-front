import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/logging/log_sink.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_telemetry.dart';

import '../../../support/fakes/fake_label_camera.dart';

class _ThrowingTelemetry extends LabelScanTelemetry {
  @override
  void emit(LabelScanTelemetryRecord record) => throw StateError('sink');
}

class _MemorySink implements LogSink {
  final lines = <String>[];

  @override
  String? get directoryPath => null;

  @override
  void write(String line) => lines.add(line);

  @override
  Future<void> flush() async {}
}

void main() {
  test('falha do destino é engolida', () {
    expect(
      () => _ThrowingTelemetry().record(LabelScanEvent.cameraOpened),
      returnsNormally,
    );
  });

  test('NoopLabelScanTelemetry não faz nada e não lança', () {
    expect(
      () => const NoopLabelScanTelemetry().record(
        LabelScanEvent.networkError,
        code: 'network',
      ),
      returnsNormally,
    );
  });

  group('filtro de dados', () {
    test('mantém scanId, código técnico, duração e tamanho', () {
      final telemetry = RecordingLabelScanTelemetry();

      telemetry.record(
        LabelScanEvent.resultQualityIssue,
        scanId: '550e8400-e29b-41d4-a716-446655440000',
        code: 'BLURRY',
        duration: const Duration(milliseconds: 1234),
        sizeBytes: 800000,
      );

      final record = telemetry.records.single;
      expect(
        record.toLogLine(),
        'event=resultQualityIssue scanId=550e8400-e29b-41d4-a716-446655440000 '
        'code=BLURRY durationMs=1234 sizeBytes=800000',
      );
    });

    test('aceita status HTTP e códigos com ponto e hífen', () {
      final telemetry = RecordingLabelScanTelemetry();

      telemetry
        ..record(LabelScanEvent.networkError, code: '413')
        ..record(
          LabelScanEvent.networkError,
          code: 'label-scan.daily-limit-reached',
        );

      expect(telemetry.records.map((r) => r.code), [
        '413',
        'label-scan.daily-limit-reached',
      ]);
    });

    for (final pii in [
      'João da Silva',
      '123.456.789-09',
      '12345678909',
      '(11) 98765-4321',
      'Rua das Flores, 10',
      'cliente@email.com',
      'data:image/webp;base64,UklGRg==',
      'SN12345678',
      'Brastemp BWK11',
    ]) {
      test('descarta código com dado de cliente ou texto lido: $pii', () {
        final telemetry = RecordingLabelScanTelemetry();

        telemetry.record(LabelScanEvent.focusSearch, scanId: pii, code: pii);

        final record = telemetry.records.single;
        expect(record.code, isNull);
        expect(record.scanId, isNull);
        expect(record.toLogLine(), 'event=focusSearch');
      });
    }
  });

  test('LoggerLabelScanTelemetry escreve a linha no AppLogger', () {
    final sink = _MemorySink();
    AppLogger.setSinkForTesting(sink);
    addTearDown(() => AppLogger.setSinkForTesting(const NoopLogSink()));

    const LoggerLabelScanTelemetry().record(
      LabelScanEvent.captureSucceeded,
      sizeBytes: 1000,
    );

    expect(
      sink.lines.single,
      endsWith(
        '[${LoggerLabelScanTelemetry.tag}] event=captureSucceeded '
        'sizeBytes=1000',
      ),
    );
  });
}
