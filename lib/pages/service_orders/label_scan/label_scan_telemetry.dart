import 'package:flutter_workshop_front/core/logging/app_logger.dart';

/// Etapas da leitura de etiqueta acompanhadas pela telemetria do app.
enum LabelScanEvent {
  cameraOpened,
  permissionDenied,
  permissionPermanentlyDenied,
  cameraUnavailable,
  captureSucceeded,
  captureFailed,
  compressionFailed,
  sendStarted,
  sendFinished,
  sendRetried,
  resultSuccess,
  resultQualityIssue,
  resultEmpty,
  retakePhoto,
  fillManually,
  focusSearch,
  sampleSaved,
  sampleDeclined,
  networkError,
}

/// Telemetria local da leitura de etiqueta (v1: log estruturado ou nada).
///
/// Só aceita dados técnicos por construção: o evento, o `scanId`, um código
/// técnico (ex.: `413`, `BLURRY`, `label-scan.daily-limit-reached`), uma
/// duração e um tamanho em bytes. Nunca recebe nome, CPF, telefone, endereço,
/// imagem/base64 nem texto lido da etiqueta ou digitado; um `scanId` ou
/// código fora do formato técnico é descartado.
///
/// Nunca lança: falha do destino é ignorada para não quebrar o fluxo.
abstract class LabelScanTelemetry {
  const LabelScanTelemetry();

  /// Registra [event]; nunca lança.
  void record(
    LabelScanEvent event, {
    String? scanId,
    String? code,
    Duration? duration,
    int? sizeBytes,
  }) {
    try {
      emit(
        LabelScanTelemetryRecord(
          event: event,
          scanId: _technical(scanId, _scanIdPattern),
          code: _technical(code, _codePattern),
          durationMs: duration?.inMilliseconds,
          sizeBytes: sizeBytes,
        ),
      );
    } on Object {
      // Telemetria nunca interrompe a leitura.
    }
  }

  /// Entrega [record] ao destino; pode lançar (o [record] público engole).
  void emit(LabelScanTelemetryRecord record);

  /// `scanId` é UUID.
  static final _scanIdPattern = RegExp(
    r'^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-'
    r'[0-9A-Fa-f]{12}$',
  );

  /// Código técnico: curto, sem espaço nem `@`.
  static final _codePattern = RegExp(r'^[A-Za-z0-9._-]{1,48}$');

  /// Cinco dígitos ou mais (mesmo separados) já podem ser CPF, telefone ou
  /// série: descarta.
  static final _digit = RegExp(r'\d');

  static String? _technical(String? value, RegExp pattern) {
    if (value == null || !pattern.hasMatch(value)) return null;
    if (pattern == _codePattern && _digit.allMatches(value).length >= 5) {
      return null;
    }
    return value;
  }
}

/// Um evento já filtrado, pronto para o destino.
class LabelScanTelemetryRecord {
  const LabelScanTelemetryRecord({
    required this.event,
    this.scanId,
    this.code,
    this.durationMs,
    this.sizeBytes,
  });

  final LabelScanEvent event;
  final String? scanId;
  final String? code;
  final int? durationMs;
  final int? sizeBytes;

  /// Linha `chave=valor` só com os campos presentes.
  String toLogLine() {
    final parts = ['event=${event.name}'];
    if (scanId != null) parts.add('scanId=$scanId');
    if (code != null) parts.add('code=$code');
    if (durationMs != null) parts.add('durationMs=$durationMs');
    if (sizeBytes != null) parts.add('sizeBytes=$sizeBytes');
    return parts.join(' ');
  }
}

/// Telemetria em log estruturado do [AppLogger].
class LoggerLabelScanTelemetry extends LabelScanTelemetry {
  const LoggerLabelScanTelemetry();

  static const tag = 'LabelScan';

  @override
  void emit(LabelScanTelemetryRecord record) =>
      AppLogger.info(tag, record.toLogLine());
}

/// Telemetria desligada.
class NoopLabelScanTelemetry extends LabelScanTelemetry {
  const NoopLabelScanTelemetry();

  @override
  void emit(LabelScanTelemetryRecord record) {}
}
