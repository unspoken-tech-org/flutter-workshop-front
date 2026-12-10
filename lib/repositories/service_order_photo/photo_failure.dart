import 'package:flutter_workshop_front/core/result/app_failure.dart';

/// Códigos de erro da API de fotos da OS.
abstract final class PhotoErrorCode {
  static const limitReached = 'service-order.photo-limit-reached';
  static const orderClosed = 'service-order.closed';
  static const uploadInvalid = 'service-order.photo-upload-invalid';
  static const storageUnavailable = 'photo-storage.unavailable';
}

/// Mensagens e retentativa das falhas de fotos, sobre o [AppFailure] comum.
extension PhotoFailure on AppFailure {
  String? get _code => switch (this) {
    RejectedFailure(:final code) => code,
    _ => null,
  };

  /// Texto em pt-BR para o usuário; [fallback] quando a falha não é
  /// específica de fotos (repete [AppFailureMessage.messageOr]).
  String photoMessageOr(String fallback) {
    final failure = this;
    if (failure is ServerFailure && failure.statusCode == 502) {
      return 'Serviço de fotos indisponível. Tente de novo em instantes.';
    }
    return switch (_code) {
      PhotoErrorCode.limitReached => 'Esta OS já tem 8 fotos.',
      PhotoErrorCode.orderClosed =>
        'Esta OS está encerrada e não aceita fotos novas.',
      PhotoErrorCode.uploadInvalid =>
        'O envio da foto não foi concluído. Tente de novo.',
      PhotoErrorCode.storageUnavailable =>
        'Serviço de fotos indisponível. Tente de novo em instantes.',
      _ => messageOr(fallback),
    };
  }

  /// Vale tentar de novo a mesma operação (rede, `429`, `5xx` ou envio
  /// incompleto); limite e OS encerrada não mudam com nova tentativa.
  bool get isRetryablePhotoFailure => switch (this) {
    NetworkFailure() || RateLimitedFailure() || ServerFailure() => true,
    RejectedFailure(:final code) =>
      code == PhotoErrorCode.uploadInvalid ||
          code == PhotoErrorCode.storageUnavailable,
    SessionFailure() || UnexpectedFailure() => false,
  };
}
