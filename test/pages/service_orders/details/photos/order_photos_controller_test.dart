import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/http/interceptors/global_error_interceptor.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_controller.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/services/service_order_photo/service_order_photo_service.dart';

import '../../../../support/fakes/fake_service_order_photo_repository.dart';
import '../../../../support/fixtures/service_order_photo_fixture.dart';
import '../../../../support/fixtures/service_order_photo_list_fixture.dart';
import '../../../../support/http/stub_http_client_adapter.dart';
import '../../../../support/ui_message_recorder.dart';

typedef _ListResult = Result<Conditional<ServiceOrderPhotoList>>;

void main() {
  final now = DateTime.utc(2026, 12, 11, 12);

  late FakeServiceOrderPhotoRepository repo;
  final created = <OrderPhotosController>[];

  OrderPhotosController build() {
    final controller = OrderPhotosController(
      orderId: 1234,
      repository: repo,
      clock: () => now,
    );
    created.add(controller);
    return controller;
  }

  /// `testWidgets` (tempo falso) que descarta os controllers antes da
  /// checagem de timers pendentes do framework.
  void photosTest(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      try {
        await body(tester);
      } finally {
        for (final c in created) {
          c.dispose();
        }
        created.clear();
      }
    });
  }

  setUp(() {
    repo = FakeServiceOrderPhotoRepository(
      list: buildPhotoList(items: samplePhotos(count: 3)),
    );
  });

  group('load', () {
    photosTest('carrega sem If-None-Match e guarda o ETag', (tester) async {
      final controller = build();
      await controller.load();

      expect(repo.listCalls, [null]);
      expect(controller.photos.map((p) => p.id), [101, 102, 103]);
      expect(controller.count, 3);
      expect(controller.loadFailure, isNull);
    });

    photosTest('falha sem lista expõe loadFailure; retry recupera', (
      tester,
    ) async {
      repo.onList = (_, _) async => const Err(NetworkFailure());
      final controller = build();
      await controller.load();
      expect(controller.loadFailure, isA<NetworkFailure>());
      expect(controller.photos, isEmpty);

      repo.onList = (_, _) async =>
          Ok(Modified(buildPhotoList(items: samplePhotos(count: 1)), '"v2"'));
      await controller.load();
      expect(controller.loadFailure, isNull);
      expect(controller.photos.single.id, 101);
    });
  });

  group('polling', () {
    photosTest('304 mantém a lista e reenvia o ETag', (tester) async {
      final controller = build();
      await controller.load();
      repo.onList = (_, _) async => const Ok(NotModified('"v1"'));

      controller.setVisible(true);
      await tester.pump(const Duration(seconds: 10));

      expect(repo.listCalls, [null, '"v1"']);
      expect(controller.photos.map((p) => p.id), [101, 102, 103]);
    });

    photosTest('URL a menos de 5 min de vencer lê sem If-None-Match', (
      tester,
    ) async {
      repo = FakeServiceOrderPhotoRepository(
        list: buildPhotoList(
          items: [
            buildPhoto(
              id: 1,
              urlExpiresAt: now.add(const Duration(minutes: 4)),
            ),
          ],
        ),
      );
      final controller = build();
      await controller.load();

      controller.setVisible(true);
      await tester.pump(const Duration(seconds: 10));

      expect(repo.listCalls, [null, null]);
    });

    photosTest('URL com folga continua condicional', (tester) async {
      repo = FakeServiceOrderPhotoRepository(
        list: buildPhotoList(
          items: [
            buildPhoto(
              id: 1,
              urlExpiresAt: now.add(const Duration(minutes: 6)),
            ),
          ],
        ),
      );
      final controller = build();
      await controller.load();

      controller.setVisible(true);
      await tester.pump(const Duration(seconds: 10));

      expect(repo.listCalls, [null, '"v1"']);
    });

    photosTest(
      'URL já vencida ao ficar visível relê na hora sem If-None-Match',
      (tester) async {
        repo = FakeServiceOrderPhotoRepository(
          list: buildPhotoList(
            items: [
              buildPhoto(
                id: 1,
                urlExpiresAt: now.subtract(const Duration(minutes: 1)),
              ),
            ],
          ),
        );
        final controller = build();
        await controller.load();
        expect(controller.imageReloadToken, 0);

        controller.setVisible(true);
        await tester.pump();

        expect(repo.listCalls, [null, null]);
        expect(controller.imageReloadToken, 1);
      },
    );

    photosTest(
      'onAppResumed zera backoff, relê sem If-None-Match e incrementa token',
      (tester) async {
        final controller = build();
        await controller.load();
        repo.onList = (_, _) async => const Err(NetworkFailure());
        controller.setVisible(true);
        await tester.pump(const Duration(seconds: 10));
        expect(repo.listCalls, [null, '"v1"']);

        repo.onList = (_, _) async =>
            Ok(Modified(buildPhotoList(items: samplePhotos(count: 1)), '"v2"'));
        controller.onAppResumed();
        await tester.pump();

        expect(repo.listCalls, [null, '"v1"', null]);
        expect(controller.imageReloadToken, 1);
        // Backoff zerado: o próximo tique roda em 10 s.
        await tester.pump(const Duration(seconds: 10));
        expect(repo.listCalls, hasLength(4));
      },
    );

    photosTest('seção escondida para o timer', (tester) async {
      final controller = build();
      await controller.load();

      controller.setVisible(true);
      await tester.pump(const Duration(seconds: 10));
      expect(repo.listCalls, hasLength(2));

      controller.setVisible(false);
      expect(controller.isPolling, isFalse);
      await tester.pump(const Duration(seconds: 60));
      expect(repo.listCalls, hasLength(2));
    });

    photosTest('dispose para o timer', (tester) async {
      final controller = OrderPhotosController(
        orderId: 1234,
        repository: repo,
        clock: () => now,
      );
      await controller.load();
      controller.setVisible(true);
      controller.dispose();

      expect(controller.isPolling, isFalse);
      await tester.pump(const Duration(seconds: 60));
      expect(repo.listCalls, [null]);
    });

    photosTest('falha na releitura mantém as fotos na tela', (tester) async {
      final controller = build();
      await controller.load();
      repo.onList = (_, _) async =>
          const Err(ServerFailure(statusCode: 502, shownGlobally: true));
      final messages = recordMessages(controller);

      controller.setVisible(true);
      await tester.pump(const Duration(seconds: 10));

      expect(repo.listCalls, hasLength(2));
      expect(controller.photos.map((p) => p.id), [101, 102, 103]);
      expect(controller.loadFailure, isNull);
      expect(messages, isEmpty);
    });

    photosTest('tique com leitura em andamento é ignorado', (tester) async {
      final controller = build();
      await controller.load();
      final pending = Completer<_ListResult>();
      repo.onList = (_, _) => pending.future;

      controller.setVisible(true);
      await tester.pump(const Duration(seconds: 10));
      await tester.pump(const Duration(seconds: 10));
      await tester.pump(const Duration(seconds: 10));
      expect(repo.listCalls, hasLength(2));

      pending.complete(const Ok(NotModified('"v1"')));
      await tester.pump();
      expect(controller.loadCommand.running, isFalse);
      expect(controller.photos, hasLength(3));
    });
  });

  group('backoff da releitura', () {
    /// Segundos (desde ligar o polling) em que houve leitura, em passos de
    /// 10 s até [until].
    Future<List<int>> pollTimes(
      WidgetTester tester, {
      required int until,
      void Function(int second)? at,
    }) async {
      final times = <int>[];
      var calls = repo.listCalls.length;
      for (var t = 10; t <= until; t += 10) {
        await tester.pump(const Duration(seconds: 10));
        at?.call(t);
        await tester.pump();
        if (repo.listCalls.length > calls) times.add(t);
        calls = repo.listCalls.length;
      }
      return times;
    }

    photosTest('falhas seguidas espaçam: 20, 30, 40, 50, 60, 60 s', (
      tester,
    ) async {
      final controller = build();
      await controller.load();
      repo.onList = (_, _) async => const Err(NetworkFailure());

      controller.setVisible(true);
      final times = await pollTimes(tester, until: 280);

      expect(times, [10, 30, 60, 100, 150, 210, 270]);
      expect(controller.photos, hasLength(3));
    });

    photosTest('sucesso na releitura volta aos 10 s', (tester) async {
      final controller = build();
      await controller.load();
      repo.onList = (_, _) async => const Err(NetworkFailure());

      controller.setVisible(true);
      final times = await pollTimes(
        tester,
        until: 50,
        at: (t) {
          if (t == 20) {
            repo.onList = (_, _) async => const Ok(NotModified('"v1"'));
          }
        },
      );

      expect(times, [10, 30, 40, 50]);
    });

    photosTest('load manual com sucesso zera o backoff', (tester) async {
      final controller = build();
      await controller.load();
      repo.onList = (_, _) async => const Err(NetworkFailure());
      controller.setVisible(true);
      // Falhas em 10 s e 30 s: a próxima ficaria para 60 s.
      expect(await pollTimes(tester, until: 30), [10, 30]);

      repo.onList = (_, _) async => const Ok(NotModified('"v1"'));
      await controller.load();
      final before = repo.listCalls.length;
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();

      expect(repo.listCalls.length, before + 1);
    });
  });

  group('releitura silenciosa', () {
    photosTest('só o polling pede silent; load e pós-exclusão não', (
      tester,
    ) async {
      final controller = build();
      await controller.load();
      controller.setVisible(true);
      await tester.pump(const Duration(seconds: 10));
      await controller.deletePhoto(101, technicianId: 7);
      await tester.pump();

      expect(repo.listSilent, [false, true, false]);
    });

    photosTest('502 no polling não mostra o aviso global; o load manual sim', (
      tester,
    ) async {
      final global = <UiMessage>[];
      var status = 200;
      final adapter = StubHttpClientAdapter(
        (_) async => status == 200
            ? ResponseBody.fromString(
                jsonEncode(photoListJson()),
                200,
                headers: {
                  Headers.contentTypeHeader: [Headers.jsonContentType],
                  'etag': ['"v1"'],
                },
              )
            : ResponseBody.fromString('', status),
      );
      final dio = testDio(adapter)
        ..interceptors.add(GlobalErrorInterceptor(onMessage: global.add));
      final controller = OrderPhotosController(
        orderId: 7,
        repository: ServiceOrderPhotoRepository(
          service: ServiceOrderPhotoService(
            ApiClient(dio),
            storage: ApiClient(Dio()..httpClientAdapter = adapter),
          ),
          clock: () => now,
          idempotencyKeyGenerator: () => 'k',
        ),
        clock: () => now,
      );
      created.add(controller);
      await tester.runAsync(controller.load);
      expect(controller.photos, hasLength(1));

      status = 502;
      controller.setVisible(true);
      await tester.pump(const Duration(seconds: 10));
      await tester.runAsync(() async {
        while (controller.loadCommand.running) {
          await Future<void>.delayed(Duration.zero);
        }
      });

      expect(adapter.requests, hasLength(2));
      expect(adapter.requests.last.extra['silent'], isTrue);
      expect(global, isEmpty);
      expect(controller.photos, hasLength(1));

      controller.setVisible(false);
      await tester.runAsync(controller.load);
      expect(adapter.requests.last.extra['silent'], isNot(true));
      expect(global, hasLength(1));
    });
  });

  group('delete', () {
    photosTest('chama o repositório com o técnico e relê sem ETag', (
      tester,
    ) async {
      final controller = build();
      await controller.load();
      final messages = recordMessages(controller);
      repo.onList = (_, _) async => Ok(
        Modified(
          buildPhotoList(
            items: samplePhotos(count: 3).where((p) => p.id != 102).toList(),
            deletions: [buildDeletion()],
          ),
          '"v2"',
        ),
      );

      final ok = await controller.deletePhoto(102, technicianId: 7);
      await tester.pump();

      expect(ok, isTrue);
      expect(repo.deleteCalls.single, (photoId: 102, technicianId: 7));
      expect(repo.listCalls.last, isNull);
      expect(controller.photos.map((p) => p.id), [101, 103]);
      expect(controller.deletions, hasLength(1));
      expect(messages, [isUiSuccess('Foto excluída.')]);
    });

    photosTest('falha mantém a foto e mostra a mensagem', (tester) async {
      final controller = build();
      await controller.load();
      final messages = recordMessages(controller);
      repo.onDelete = (_, _, _) async => const Err(
        ConflictFailure(
          message: 'x',
          code: 'service-order.photo-limit-reached',
          statusCode: 409,
        ),
      );

      final ok = await controller.deletePhoto(102, technicianId: 7);

      expect(ok, isFalse);
      expect(controller.photos.map((p) => p.id), [101, 102, 103]);
      expect(messages, [isUiError('Esta OS já tem 8 fotos.')]);
    });

    photosTest('502 já avisado globalmente não repete a mensagem', (
      tester,
    ) async {
      final controller = build();
      await controller.load();
      final messages = recordMessages(controller);
      repo.onDelete = (_, _, _) async =>
          const Err(ServerFailure(statusCode: 502, shownGlobally: true));

      await controller.deletePhoto(102, technicianId: 7);

      expect(controller.photos, hasLength(3));
      expect(messages, isEmpty);
    });

    photosTest('leitura iniciada antes da exclusão é descartada e refeita', (
      tester,
    ) async {
      final controller = build();
      await controller.load();
      final stale = Completer<_ListResult>();
      repo.onList = (_, _) => stale.future;
      controller.setVisible(true);
      await tester.pump(const Duration(seconds: 10));
      expect(repo.listCalls, hasLength(2));

      // Exclusão termina enquanto a leitura antiga ainda está no ar.
      final fresh = buildPhotoList(
        items: samplePhotos(count: 3).where((p) => p.id != 101).toList(),
      );
      await controller.deletePhoto(101, technicianId: 7);
      expect(controller.photos.map((p) => p.id), [102, 103]);

      repo.onList = (_, _) async => Ok(Modified(fresh, '"v3"'));
      // A resposta velha ainda traz a foto 101.
      stale.complete(
        Ok(Modified(buildPhotoList(items: samplePhotos(count: 3)), '"v2"')),
      );
      await tester.pump();

      expect(repo.listCalls, hasLength(3));
      expect(repo.listCalls.last, isNull);
      expect(controller.loadCommand.running, isFalse);
      expect(controller.photos.map((p) => p.id), [102, 103]);
    });

    photosTest('tique durante a exclusão é ignorado', (tester) async {
      final controller = build();
      await controller.load();
      final deleting = Completer<Result<void>>();
      repo.onDelete = (_, _, _) => deleting.future;
      controller.setVisible(true);

      final done = controller.deletePhoto(101, technicianId: 7);
      await tester.pump(const Duration(seconds: 10));
      expect(repo.listCalls, hasLength(1));

      deleting.complete(const Ok(null));
      await done;
      await tester.pump();
      expect(controller.deleteCommand.running, isFalse);
      expect(repo.listCalls, hasLength(2));
    });
  });
}
