import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';

/// Endpoints de fotos da OS e o PUT direto no storage.
///
/// [storage] é um `ApiClient` sobre um `Dio` sem os interceptors do app
/// (sem `baseUrl` nem JWT): as URLs assinadas apontam para o storage, que
/// nunca recebe o token.
class ServiceOrderPhotoService {
  ServiceOrderPhotoService(this._api, {required ApiClient storage})
    : _storage = storage;

  final ApiClient _api;
  final ApiClient _storage;

  String _base(int orderId) => '/v1/service-orders/$orderId/photos';

  Future<Result<PhotoUploadIntent>> createIntent(
    int orderId,
    PhotoIntentRequest request, {
    required String idempotencyKey,
  }) {
    return _api.send(
      (dio) => dio.post<dynamic>(
        _base(orderId),
        data: request.toJson(),
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      expectedStatus: {200, 201},
      decode: (data) => PhotoUploadIntent.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<ServiceOrderPhoto>> confirm(int orderId, int photoId) {
    return _api.send(
      (dio) => dio.post<dynamic>('${_base(orderId)}/$photoId/confirm'),
      decode: (data) => ServiceOrderPhoto.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<Conditional<ServiceOrderPhotoList>>> list(
    int orderId, {
    String? etag,
    bool silent = false,
  }) {
    return _api.sendConditional(
      (dio, options) => dio.get<dynamic>(_base(orderId), options: options),
      ifNoneMatch: etag,
      silent: silent,
      decode: (data) => ServiceOrderPhotoList.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<void>> delete(int orderId, int photoId, {int? technicianId}) {
    return _api.send(
      (dio) => dio.delete<dynamic>(
        '${_base(orderId)}/$photoId',
        queryParameters: {'technicianId': ?technicianId},
      ),
      expectedStatus: {204},
      decode: (_) {},
    );
  }

  /// Tamanho de cada pedaço do PUT no storage.
  static const int uploadChunkSize = 64 * 1024;

  /// [bytes] em pedaços de [uploadChunkSize] (sem cópia).
  static Iterable<List<int>> storageChunks(Uint8List bytes) sync* {
    for (var start = 0; start < bytes.length; start += uploadChunkSize) {
      final end = start + uploadChunkSize < bytes.length
          ? start + uploadChunkSize
          : bytes.length;
      yield Uint8List.sublistView(bytes, start, end);
    }
  }

  /// PUT de [bytes] em [url] (absoluta, assinada) com exatamente
  /// [requiredHeaders]; o `Content-Length` sai sempre do tamanho de [bytes].
  ///
  /// `403` do storage (URL expirada/inválida) não é sessão do app: vira
  /// `ValidationFailure` com o código `photo-storage.upload-expired` (refazer a intenção).
  Future<Result<void>> putToStorage(
    String url,
    Uint8List bytes, {
    required Map<String, String> requiredHeaders,
    ProgressCallback? onProgress,
  }) async {
    final headers = <String, Object>{
      for (final e in requiredHeaders.entries)
        if (e.key.toLowerCase() != Headers.contentLengthHeader) e.key: e.value,
      Headers.contentLengthHeader: bytes.length,
    };
    final result = await _storage.send(
      (dio) => dio.put<dynamic>(
        url,
        // Em pedaços: o progresso ([onProgress]) avança a cada pedaço
        // enviado, em vez de saltar de 0 a 100%.
        data: Stream<List<int>>.fromIterable(storageChunks(bytes)),
        options: Options(headers: headers),
        onSendProgress: onProgress,
      ),
      expectedStatus: {200, 201, 204},
      decode: (_) {},
    );
    if (result case Err(failure: SessionFailure(statusCode: 403))) {
      return const Err(
        ValidationFailure(
          message: 'O envio da foto expirou.',
          code: 'photo-storage.upload-expired',
          statusCode: 403,
        ),
      );
    }
    return result;
  }
}
