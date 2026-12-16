import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/photo_failure.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/services/service_order_photo/service_order_photo_service.dart';

import '../../support/http/stub_http_client_adapter.dart';

const _request = PhotoIntentRequest(
  category: PhotoCategory.entrada,
  technicianId: 3,
  contentType: 'image/webp',
  sizeBytes: 10,
  thumbnailSizeBytes: 5,
  width: 10,
  height: 10,
);

class _Harness {
  _Harness(StubResponseHandler handler)
    : adapter = StubHttpClientAdapter(handler) {
    final api = ApiClient(testDio(adapter));
    repository = ServiceOrderPhotoRepository(
      service: ServiceOrderPhotoService(api, storage: api),
      clock: () => now,
      idempotencyKeyGenerator: () => 'key-${++keys}',
    );
  }

  final StubHttpClientAdapter adapter;
  late final ServiceOrderPhotoRepository repository;
  DateTime now = DateTime.utc(2026, 12, 8, 22);
  int keys = 0;

  List<Object?> get sentKeys =>
      adapter.requests.map((r) => r.headers['Idempotency-Key']).toList();
}

ResponseBody _error(int status, String code) => ResponseBody.fromString(
  '{"error":{"code":"$code","message":"msg da API"}}',
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Future<ResponseBody> _intent(RequestOptions _) async => ResponseBody.fromString(
  '{"photoId":41,"uploadUrl":"https://s/u","thumbnailUploadUrl":"https://s/t",'
  '"requiredHeaders":{"Content-Type":"image/webp"},'
  '"expiresAt":"2026-12-08T22:10:00Z"}',
  201,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

AppFailure _failure(Result<Object?> result) => (result as Err).failure;

void main() {
  late bool mirrorBefore;
  setUp(() {
    mirrorBefore = AppLogger.mirrorToConsole;
    AppLogger.mirrorToConsole = false;
  });
  tearDown(() => AppLogger.mirrorToConsole = mirrorBefore);

  group('createIntent: Idempotency-Key', () {
    test('reusa a chave do mesmo envio antes de expiresAt', () async {
      final h = _Harness(_intent);

      await h.repository.createIntent(7, _request, localUploadId: 'a');
      h.now = DateTime.utc(2026, 12, 8, 22, 9, 59);
      await h.repository.createIntent(7, _request, localUploadId: 'a');

      expect(h.sentKeys, ['key-1', 'key-1']);
    });

    test('gera chave nova depois de expiresAt', () async {
      final h = _Harness(_intent);

      await h.repository.createIntent(7, _request, localUploadId: 'a');
      h.now = DateTime.utc(2026, 12, 8, 22, 10);
      await h.repository.createIntent(7, _request, localUploadId: 'a');

      expect(h.sentKeys, ['key-1', 'key-2']);
    });

    test('reusa a chave após falha sem resposta de intenção', () async {
      var calls = 0;
      final h = _Harness(
        (o) async => ++calls == 1
            ? _error(502, 'photo-storage.unavailable')
            : _intent(o),
      );

      final first = await h.repository.createIntent(
        7,
        _request,
        localUploadId: 'a',
      );
      await h.repository.createIntent(7, _request, localUploadId: 'a');

      expect(first.isErr, isTrue);
      expect(h.sentKeys, ['key-1', 'key-1']);
    });

    test('envios locais diferentes usam chaves diferentes', () async {
      final h = _Harness(_intent);

      await h.repository.createIntent(7, _request, localUploadId: 'a');
      await h.repository.createIntent(7, _request, localUploadId: 'b');

      expect(h.sentKeys, ['key-1', 'key-2']);
    });

    test('forgetIntent descarta a chave', () async {
      final h = _Harness(_intent);

      await h.repository.createIntent(7, _request, localUploadId: 'a');
      h.repository.forgetIntent('a');
      await h.repository.createIntent(7, _request, localUploadId: 'a');

      expect(h.sentKeys, ['key-1', 'key-2']);
    });
  });

  group('erros de fotos', () {
    Future<AppFailure> intentFailure(int status, String code) async {
      final h = _Harness((_) async => _error(status, code));
      return _failure(
        await h.repository.createIntent(7, _request, localUploadId: 'a'),
      );
    }

    test('limite → ConflictFailure com mensagem de 8 fotos', () async {
      final failure = await intentFailure(409, PhotoErrorCode.limitReached);

      expect(failure, isA<ConflictFailure>());
      expect(failure.photoMessageOr('x'), 'Esta OS já tem 8 fotos.');
      expect(failure.isRetryablePhotoFailure, isFalse);
    });

    test('OS encerrada → mensagem própria', () async {
      final failure = await intentFailure(409, PhotoErrorCode.orderClosed);

      expect(
        failure.photoMessageOr('x'),
        'Esta OS está encerrada e não aceita fotos novas.',
      );
      expect(failure.isRetryablePhotoFailure, isFalse);
    });

    test('envio inválido (422 no confirm) → retentável', () async {
      final h = _Harness(
        (_) async => _error(422, PhotoErrorCode.uploadInvalid),
      );

      final failure = _failure(await h.repository.confirm(7, 41));

      expect(failure, isA<ValidationFailure>());
      expect(
        failure.photoMessageOr('x'),
        'O envio da foto não foi concluído. Tente de novo.',
      );
      expect(failure.isRetryablePhotoFailure, isTrue);
    });

    test('storage indisponível (502) → retentável', () async {
      final failure = await intentFailure(
        502,
        PhotoErrorCode.storageUnavailable,
      );

      expect(failure, isA<ServerFailure>());
      expect(
        failure.photoMessageOr('x'),
        'Serviço de fotos indisponível. Tente de novo em instantes.',
      );
      expect(failure.isRetryablePhotoFailure, isTrue);
    });

    test('código desconhecido usa a mensagem da API', () async {
      final failure = await intentFailure(400, 'validation.error');

      expect(failure.photoMessageOr('x'), 'msg da API');
    });
  });

  group('delete', () {
    test('404 conta como sucesso', () async {
      final h = _Harness(
        (_) async => _error(404, 'service-order.photo-not-found'),
      );

      final result = await h.repository.delete(7, 41, technicianId: 3);

      expect(result.isOk, isTrue);
    });

    test('502 é falha retentável', () async {
      final h = _Harness(
        (_) async => _error(502, PhotoErrorCode.storageUnavailable),
      );

      final result = await h.repository.delete(7, 41, technicianId: 3);

      expect(_failure(result).isRetryablePhotoFailure, isTrue);
    });
  });

  group('list', () {
    test('repassa o etag e devolve Modified', () async {
      final h = _Harness(
        (_) async => ResponseBody.fromString(
          '{"count":0,"max":8,"items":[],"deletions":[]}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            'etag': ['"e9"'],
          },
        ),
      );

      final result = await h.repository.list(7, etag: '"e8"');

      expect(h.adapter.requests.single.headers['If-None-Match'], '"e8"');
      expect(result.valueOrNull, isA<Modified<ServiceOrderPhotoList>>());
      expect(result.valueOrNull!.etag, '"e9"');
    });
  });

  group('idempotência e storage', () {
    test('idempotency.request.in.progress (409) é retentável', () async {
      final h = _Harness(
        (_) async => _error(409, PhotoErrorCode.idempotencyInProgress),
      );

      final result = await h.repository.createIntent(
        7,
        _request,
        localUploadId: 'a',
      );

      expect(_failure(result).isRetryablePhotoFailure, isTrue);
    });

    test('idempotency.key.reused (422) descarta a chave', () async {
      var calls = 0;
      final h = _Harness(
        (o) async => ++calls == 1
            ? _error(422, PhotoErrorCode.idempotencyKeyReused)
            : _intent(o),
      );

      final first = await h.repository.createIntent(
        7,
        _request,
        localUploadId: 'a',
      );
      await h.repository.createIntent(7, _request, localUploadId: 'a');

      expect(
        _failure(first).photoMessageOr('x'),
        'O envio da foto expirou. Tente de novo.',
      );
      expect(h.sentKeys, ['key-1', 'key-2']);
    });

    test('403 no PUT do storage descarta a chave da intenção', () async {
      final h = _Harness(
        (o) async =>
            o.method == 'PUT' ? ResponseBody.fromString('', 403) : _intent(o),
      );

      await h.repository.createIntent(7, _request, localUploadId: 'a');
      final put = await h.repository.uploadToStorage(
        'https://s/u',
        Uint8List.fromList([1]),
        requiredHeaders: {'Content-Type': 'image/webp'},
        localUploadId: 'a',
      );
      await h.repository.createIntent(7, _request, localUploadId: 'a');

      expect(_failure(put).isRetryablePhotoFailure, isTrue);
      expect(
        h.adapter.requests
            .where((r) => r.method == 'POST')
            .map((r) => r.headers['Idempotency-Key']),
        ['key-1', 'key-2'],
      );
    });
  });
}
