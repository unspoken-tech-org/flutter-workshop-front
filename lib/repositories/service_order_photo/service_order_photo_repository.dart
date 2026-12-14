import 'dart:typed_data';

import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/photo_failure.dart';
import 'package:flutter_workshop_front/services/service_order_photo/service_order_photo_service.dart';

/// Fotos da OS.
///
/// Guarda a `Idempotency-Key` de cada envio local ([createIntent] com o mesmo
/// `localUploadId`): retentativas reutilizam a chave enquanto a intenção não
/// expirou (`expiresAt`); depois disso, geram uma chave nova.
class ServiceOrderPhotoRepository {
  ServiceOrderPhotoRepository({
    required ServiceOrderPhotoService service,
    required DateTime Function() clock,
    required String Function() idempotencyKeyGenerator,
  }) : _service = service,
       _clock = clock,
       _newKey = idempotencyKeyGenerator;

  final ServiceOrderPhotoService _service;
  final DateTime Function() _clock;
  final String Function() _newKey;
  final Map<String, _PendingIntent> _pending = {};

  Future<Result<PhotoUploadIntent>> createIntent(
    int orderId,
    PhotoIntentRequest request, {
    required String localUploadId,
  }) async {
    final key = _keyFor(localUploadId);
    final result = await _service.createIntent(
      orderId,
      request,
      idempotencyKey: key,
    );
    switch (result) {
      case Ok(:final value):
        _pending[localUploadId] = _PendingIntent(key, value.expiresAt);
      case Err(
        failure: RejectedFailure(code: PhotoErrorCode.idempotencyKeyReused),
      ):
        forgetIntent(localUploadId);
      case Err():
        break;
    }
    return result;
  }

  /// Esquece a chave do envio local (concluído ou abandonado).
  void forgetIntent(String localUploadId) => _pending.remove(localUploadId);

  String _keyFor(String localUploadId) {
    final pending = _pending[localUploadId];
    if (pending != null &&
        (pending.expiresAt == null ||
            _clock().toUtc().isBefore(pending.expiresAt!))) {
      return pending.key;
    }
    final key = _newKey();
    _pending[localUploadId] = _PendingIntent(key, null);
    return key;
  }

  /// PUT no storage. URL expirada (`403`) descarta a chave de
  /// [localUploadId]: a próxima intenção usa uma `Idempotency-Key` nova
  /// (cobre também relógio do aparelho atrasado em relação ao servidor).
  /// [onProgress] recebe os bytes enviados e o total.
  Future<Result<void>> uploadToStorage(
    String url,
    Uint8List bytes, {
    required Map<String, String> requiredHeaders,
    required String localUploadId,
    void Function(int sent, int total)? onProgress,
  }) async {
    final result = await _service.putToStorage(
      url,
      bytes,
      requiredHeaders: requiredHeaders,
      onProgress: onProgress,
    );
    if (result case Err(
      failure: RejectedFailure(code: PhotoErrorCode.uploadExpired),
    )) {
      forgetIntent(localUploadId);
    }
    return result;
  }

  Future<Result<ServiceOrderPhoto>> confirm(int orderId, int photoId) =>
      _service.confirm(orderId, photoId);

  /// Lista com `If-None-Match: [etag]`; [NotModified] quando nada mudou.
  /// [silent] evita o aviso global em falha (releitura em segundo plano).
  Future<Result<Conditional<ServiceOrderPhotoList>>> list(
    int orderId, {
    String? etag,
    bool silent = false,
  }) => _service.list(orderId, etag: etag, silent: silent);

  /// Exclui (confirmada, exige [technicianId]) ou cancela (pendente).
  /// `404` conta como sucesso: a foto já não existe.
  Future<Result<void>> delete(
    int orderId,
    int photoId, {
    int? technicianId,
  }) async {
    final result = await _service.delete(
      orderId,
      photoId,
      technicianId: technicianId,
    );
    if (result case Err(failure: NotFoundFailure())) return const Ok(null);
    return result;
  }
}

class _PendingIntent {
  const _PendingIntent(this.key, this.expiresAt);

  final String key;

  /// `null` enquanto nenhuma tentativa recebeu resposta.
  final DateTime? expiresAt;
}
