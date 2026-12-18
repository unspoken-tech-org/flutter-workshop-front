import 'dart:typed_data';

import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/label_scan/label_scan_result.dart';
import 'package:flutter_workshop_front/services/label_scan/label_scan_service.dart';

class LabelScanRepository {
  LabelScanRepository(this._service);

  final LabelScanService _service;

  Future<Result<LabelScanResult>> scan({
    required int customerId,
    required Uint8List bytes,
    required String mediaType,
  }) =>
      _service.scan(customerId: customerId, bytes: bytes, mediaType: mediaType);

  Future<Result<LabelScanSampleSaved>> saveSample({
    required String scanId,
    required Uint8List bytes,
    required String mediaType,
  }) => _service.saveSample(scanId: scanId, bytes: bytes, mediaType: mediaType);
}

/// Como a falha de `POST /v1/label-scans` é apresentada.
enum LabelScanErrorKind {
  /// Rede/timeout: "Tentar de novo" faz sentido.
  network,

  /// `415`/`413`/`400`: a foto não serve; tirar outra.
  invalidPhoto,

  /// `429 label-scan.daily-limit-reached`: só manual.
  dailyLimit,

  /// `503 label-extraction.unavailable` (ou outro `5xx`): reenviar a mesma
  /// foto ou preencher manualmente.
  unavailable,

  other,
}

/// Falha do scan já traduzida para o usuário (sem detalhe técnico).
class LabelScanError {
  const LabelScanError(this.kind, this.message, {this.code});

  final LabelScanErrorKind kind;
  final String message;

  /// Código técnico para a telemetria (`415`, `label-scan.daily-limit-reached`).
  final String? code;

  bool get canRetry =>
      kind == LabelScanErrorKind.network ||
      kind == LabelScanErrorKind.invalidPhoto ||
      kind == LabelScanErrorKind.unavailable ||
      kind == LabelScanErrorKind.other;

  factory LabelScanError.from(AppFailure failure) {
    return switch (failure) {
      NetworkFailure() => const LabelScanError(
        LabelScanErrorKind.network,
        'Sem conexão para ler a etiqueta. Verifique a internet e tente de novo.',
        code: 'network',
      ),
      RateLimitedFailure(:final retryAfter) => LabelScanError(
        LabelScanErrorKind.dailyLimit,
        'O limite diário de leituras de etiqueta foi atingido'
        '${_retryLabel(retryAfter)}. Preencha o aparelho manualmente.',
        code: 'label-scan.daily-limit-reached',
      ),
      ServerFailure(:final statusCode) => LabelScanError(
        LabelScanErrorKind.unavailable,
        'A leitura de etiquetas está indisponível agora. '
        'Tente de novo ou preencha o aparelho manualmente.',
        code: '$statusCode',
      ),
      RejectedFailure(:final statusCode, :final code)
          when statusCode == 415 || code == 'label-scan.unsupported-media' =>
        const LabelScanError(
          LabelScanErrorKind.invalidPhoto,
          'Formato de foto não aceito. Tire outra foto.',
          code: '415',
        ),
      RejectedFailure(statusCode: 413) => const LabelScanError(
        LabelScanErrorKind.invalidPhoto,
        'A foto ficou grande demais. Tire outra foto.',
        code: '413',
      ),
      ValidationFailure(statusCode: 400) => const LabelScanError(
        LabelScanErrorKind.invalidPhoto,
        'Não foi possível enviar a foto. Tire outra foto.',
        code: '400',
      ),
      _ => const LabelScanError(
        LabelScanErrorKind.other,
        'Não foi possível ler a etiqueta. Tente de novo ou preencha manualmente.',
        code: 'error',
      ),
    };
  }

  static String _retryLabel(Duration? retryAfter) {
    if (retryAfter == null || retryAfter <= Duration.zero) return '';
    final hours = retryAfter.inMinutes / 60;
    if (hours >= 1) return ' (libera em cerca de ${hours.ceil()} h)';
    return ' (libera em cerca de ${retryAfter.inMinutes.clamp(1, 59)} min)';
  }
}

/// Mensagem não bloqueante para a falha de `PUT .../sample`.
String labelSampleErrorMessage(AppFailure failure) => switch (failure) {
  ConflictFailure() => 'Esta foto não pode mais ser salva para análise.',
  ServerFailure(statusCode: 502) =>
    'Não foi possível salvar a foto agora. Tente de novo mais tarde.',
  _ => 'Não foi possível salvar a foto para análise.',
};
