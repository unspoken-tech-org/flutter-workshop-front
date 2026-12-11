import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/photo_failure.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/services/service_order_photo/service_order_photo_service.dart';

import '../../support/fixtures/service_order_photo_fixture.dart';
import '../../support/http/stub_http_client_adapter.dart';

/// Captura também o corpo enviado (o stub comum não lê o stream).
class _BodyCapturingAdapter implements HttpClientAdapter {
  RequestOptions? request;
  final List<int> body = [];
  final List<int> chunkSizes = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        body.addAll(chunk);
        chunkSizes.add(chunk.length);
      }
    }
    return ResponseBody.fromString('', 200);
  }

  @override
  void close({bool force = false}) {}
}

const _request = PhotoIntentRequest(
  category: PhotoCategory.defeito,
  technicianId: 3,
  contentType: 'image/webp',
  sizeBytes: 231044,
  thumbnailSizeBytes: 18210,
  width: 1600,
  height: 1200,
);

ServiceOrderPhotoService _service(
  HttpClientAdapter api, {
  HttpClientAdapter? storage,
}) => ServiceOrderPhotoService(
  ApiClient(testDio(api)),
  storage: ApiClient(Dio()..httpClientAdapter = storage ?? api),
);

void main() {
  group('createIntent', () {
    test('POST com Idempotency-Key e corpo; 201 vira intenção', () async {
      final adapter = StubHttpClientAdapter.json(
        status: 201,
        data: photoIntentJson(),
      );

      final result = await _service(
        adapter,
      ).createIntent(7, _request, idempotencyKey: 'k-1');

      final sent = adapter.requests.single;
      expect(sent.method, 'POST');
      expect(sent.path, '/v1/service-orders/7/photos');
      expect(sent.headers['Idempotency-Key'], 'k-1');
      expect(sent.data, _request.toJson());
      expect(result.valueOrNull!.photoId, 41);
    });
  });

  group('confirm', () {
    test('POST sem corpo; 200 vira a foto', () async {
      final adapter = StubHttpClientAdapter.json(data: photoItemJson());

      final result = await _service(adapter).confirm(7, 41);

      final sent = adapter.requests.single;
      expect(sent.method, 'POST');
      expect(sent.path, '/v1/service-orders/7/photos/41/confirm');
      expect(sent.data, isNull);
      expect(sent.headers.containsKey('Idempotency-Key'), isFalse);
      expect(result.valueOrNull!.id, 41);
    });
  });

  group('list', () {
    test('envia If-None-Match e devolve NotModified em 304', () async {
      final adapter = StubHttpClientAdapter(
        (_) async => ResponseBody.fromString('', 304),
      );

      final result = await _service(adapter).list(7, etag: '"e1"');

      expect(adapter.requests.single.headers['If-None-Match'], '"e1"');
      expect(result.valueOrNull, isA<NotModified<ServiceOrderPhotoList>>());
      expect(result.valueOrNull!.etag, '"e1"');
    });

    test('200 devolve Modified com a lista e o ETag', () async {
      final adapter = StubHttpClientAdapter.json(
        data: photoListJson(),
        headers: {
          'etag': ['"e2"'],
        },
      );

      final result = await _service(adapter).list(7);

      final value = result.valueOrNull! as Modified<ServiceOrderPhotoList>;
      expect(value.etag, '"e2"');
      expect(value.value.items.single.id, 41);
    });

    test('silent repassa extra[silent] ao interceptor', () async {
      final adapter = StubHttpClientAdapter.json(data: photoListJson());

      await _service(adapter).list(7, silent: true);
      await _service(adapter).list(7);

      expect(adapter.requests.first.extra['silent'], isTrue);
      expect(adapter.requests.last.extra['silent'], isNull);
    });
  });

  group('delete', () {
    test('DELETE com technicianId; 204 é sucesso', () async {
      final adapter = StubHttpClientAdapter.fixed(status: 204, body: '');

      final result = await _service(adapter).delete(7, 41, technicianId: 3);

      final sent = adapter.requests.single;
      expect(sent.method, 'DELETE');
      expect(sent.path, '/v1/service-orders/7/photos/41');
      expect(sent.queryParameters, {'technicianId': 3});
      expect(result.isOk, isTrue);
    });

    test('sem technicianId não envia o parâmetro (cancelamento)', () async {
      final adapter = StubHttpClientAdapter.fixed(status: 204, body: '');

      await _service(adapter).delete(7, 41);

      expect(adapter.requests.single.queryParameters, isEmpty);
    });
  });

  group('putToStorage', () {
    test('PUT na URL absoluta com só os headers exigidos e sem JWT', () async {
      final storage = _BodyCapturingAdapter();
      final bytes = Uint8List.fromList([1, 2, 3, 4]);

      final result =
          await _service(
            StubHttpClientAdapter.json(),
            storage: storage,
          ).putToStorage(
            'https://storage.test/up/41?sig=abc',
            bytes,
            requiredHeaders: {
              'Content-Type': 'image/webp',
              'Content-Length': '4',
            },
          );

      final sent = storage.request!;
      expect(result.isOk, isTrue);
      expect(sent.method, 'PUT');
      expect(sent.uri.toString(), 'https://storage.test/up/41?sig=abc');
      final headers = sent.headers.map((k, v) => MapEntry(k.toLowerCase(), v));
      expect(headers.keys.toSet(), {'content-type', 'content-length'});
      expect(headers['content-type'], 'image/webp');
      expect(headers['content-length'], 4);
      expect(headers.containsKey('authorization'), isFalse);
      expect(storage.body, [1, 2, 3, 4]);
    });
  });

  group('putToStorage: progresso', () {
    test('envia em pedaços de 64 KB com progresso crescente', () async {
      final storage = _BodyCapturingAdapter();
      final bytes = Uint8List.fromList(
        List.generate(200 * 1024, (i) => i % 251),
      );
      final progress = <(int, int)>[];

      final result =
          await _service(
            StubHttpClientAdapter.json(),
            storage: storage,
          ).putToStorage(
            'https://storage.test/up/41',
            bytes,
            requiredHeaders: {'Content-Type': 'image/webp'},
            onProgress: (sent, total) => progress.add((sent, total)),
          );

      expect(result.isOk, isTrue);
      expect(storage.body, bytes);
      expect(storage.chunkSizes, [65536, 65536, 65536, 8192]);
      expect(
        storage.request!.headers[Headers.contentLengthHeader],
        bytes.length,
      );
      expect(progress.map((p) => p.$1), [65536, 131072, 196608, 204800]);
      expect(progress.every((p) => p.$2 == bytes.length), isTrue);
    });
  });

  group('putToStorage: falhas', () {
    late bool mirrorBefore;
    setUp(() {
      mirrorBefore = AppLogger.mirrorToConsole;
      AppLogger.mirrorToConsole = false;
    });
    tearDown(() => AppLogger.mirrorToConsole = mirrorBefore);

    Future<AppFailure> putWith(StubResponseHandler handler) async {
      final storage = AppDependencies.createStorageDio()
        ..httpClientAdapter = StubHttpClientAdapter(handler);
      final service = ServiceOrderPhotoService(
        ApiClient(testDio(StubHttpClientAdapter.json())),
        storage: ApiClient(storage),
      );
      final result = await service.putToStorage(
        'https://storage.test/up/41',
        Uint8List.fromList([1]),
        requiredHeaders: {'Content-Type': 'image/webp'},
      );
      return (result as Err).failure;
    }

    test('403 do storage vira upload expirado, retentável', () async {
      final failure = await putWith(
        (_) async => ResponseBody.fromString('<Error/>', 403),
      );

      expect(failure, isNot(isA<SessionFailure>()));
      expect(
        failure,
        isA<ValidationFailure>().having(
          (f) => f.code,
          'code',
          PhotoErrorCode.uploadExpired,
        ),
      );
      expect(failure.isRetryablePhotoFailure, isTrue);
      expect(
        failure.photoMessageOr('x'),
        'O envio da foto expirou. Tente de novo.',
      );
    });

    test('timeout de envio vira NetworkFailure retentável', () async {
      final failure = await putWith(
        (options) async => throw DioException(
          requestOptions: options,
          type: DioExceptionType.sendTimeout,
        ),
      );

      expect(failure, isA<NetworkFailure>());
      expect(failure.isRetryablePhotoFailure, isTrue);
    });
  });
}
