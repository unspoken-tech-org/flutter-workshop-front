import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/order_photo_uploads_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_picker.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/photo_failure.dart';

import '../../../../../support/fakes/fake_photo_capture.dart';
import '../../../../../support/fakes/fake_service_order_photo_repository.dart';
import '../../../../../support/fixtures/service_order_photo_list_fixture.dart';
import '../../../../../support/ui_message_recorder.dart';

final _t0 = DateTime.utc(2026, 12, 11, 12);

PhotoUploadIntent _intent(int photoId, {DateTime? expiresAt}) =>
    PhotoUploadIntent(
      photoId: photoId,
      uploadUrl: 'up/$photoId',
      thumbnailUploadUrl: 'thumb/$photoId',
      requiredHeaders: const {'Content-Type': 'image/webp'},
      expiresAt: expiresAt ?? _t0.add(const Duration(minutes: 10)),
    );

const _expired = ValidationFailure(
  message: 'O envio da foto expirou.',
  code: PhotoErrorCode.uploadExpired,
  statusCode: 403,
);

class _Harness {
  _Harness() {
    var nextPhotoId = 41;
    repo.onCreateIntent = (_, _) async => Ok(_intent(nextPhotoId++));
    repo.onConfirm = (photoId) async =>
        Ok(buildPhoto(id: photoId, category: PhotoCategory.defeito));
    controller = OrderPhotoUploadsController(
      orderId: 1234,
      repository: repo,
      capture: PhotoCapture(
        picker: picker,
        compressor: PhotoCompressor(encoder),
      ),
      clock: () => now,
      localIdGenerator: () => 'local-${++_ids}',
    );
    addTearDown(() {
      if (!controller.isDisposed) controller.dispose();
    });
  }

  final repo = FakeServiceOrderPhotoRepository();
  final picker = FakePhotoPicker();
  final encoder = FakePhotoImageEncoder();
  late final OrderPhotoUploadsController controller;
  DateTime now = _t0;
  int _ids = 0;

  Future<void> capture({
    PhotoCategory category = PhotoCategory.defeito,
    int technicianId = 3,
  }) => controller.capture(
    source: PhotoSource.camera,
    category: category,
    technicianId: technicianId,
  );
}

void main() {
  group('envio', () {
    test('intenção → PUT da foto → PUT da miniatura → confirmação', () async {
      final h = _Harness();
      final confirmed = <ServiceOrderPhoto>[];
      h.controller.confirmed.listen(confirmed.add);

      await h.capture();

      expect(h.repo.calls, [
        'intent',
        'put:up/41',
        'put:thumb/41',
        'confirm:41',
        'forget:local-1',
      ]);
      expect(confirmed.single.id, 41);
      expect(h.controller.uploads, isEmpty);
      expect(h.picker.discarded, 1, reason: 'o original não fica guardado');
    });

    test('categoria, técnico e medidas reais vão na intenção', () async {
      final h = _Harness();

      await h.capture(category: PhotoCategory.pronto, technicianId: 7);

      final call = h.repo.intentCalls.single;
      expect(call.localUploadId, 'local-1');
      expect(call.request.toJson(), {
        'category': 'PRONTO',
        'technicianId': 7,
        'contentType': 'image/webp',
        'sizeBytes': 1000 + 1200,
        'thumbnailSizeBytes': 1000 + 240,
        'width': 1600,
        'height': 1200,
      });
    });

    test(
      'estados: preparando → enviando (progresso) → some ao concluir',
      () async {
        final h = _Harness();
        final put = Completer<Result<void>>();
        void Function(int, int)? progress;
        h.repo.onUpload = (url, bytes, onProgress) {
          if (url.startsWith('thumb')) return Future.value(const Ok(null));
          progress = onProgress;
          return put.future;
        };
        final seen = <PhotoUploadStatus>[];
        h.controller.addListener(() {
          final uploads = h.controller.uploads;
          if (uploads.isNotEmpty) seen.add(uploads.single.status);
        });

        final done = h.capture();
        await pumpEventQueue();
        expect(h.controller.uploads.single.status, PhotoUploadStatus.sending);
        expect(h.controller.pendingCount, 1);
        progress!(50, 100);
        expect(h.controller.uploads.single.progress, closeTo(0.45, 0.001));
        put.complete(const Ok(null));
        await done;

        expect(seen.first, PhotoUploadStatus.preparing);
        expect(seen, contains(PhotoUploadStatus.sending));
        expect(h.controller.uploads, isEmpty);
        expect(h.controller.pendingCount, 0);
      },
    );

    test('segunda foto durante um envio: cada uma termina sozinha', () async {
      final h = _Harness();
      final firstPut = Completer<Result<void>>();
      h.repo.onUpload = (url, _, _) =>
          url == 'up/41' ? firstPut.future : Future.value(const Ok(null));

      final first = h.capture();
      await pumpEventQueue();
      expect(h.controller.pendingCount, 1);

      await h.capture();
      expect(h.repo.calls, contains('confirm:42'));
      expect(h.controller.pendingCount, 1);

      firstPut.complete(const Err(NetworkFailure()));
      await first;
      expect(h.controller.uploads.single.status, PhotoUploadStatus.failed);
      expect(h.repo.calls, isNot(contains('confirm:41')));
    });

    test('câmera já aberta: segundo toque é ignorado', () async {
      final h = _Harness();
      final camera = Completer<PickedPhoto?>();
      h.picker.onPick = (_) => camera.future;

      final first = h.capture();
      await h.capture();
      expect(h.picker.sources, hasLength(1));
      camera.complete(null);
      await first;
    });
  });

  group('falha e retentativa', () {
    test('Tentar de novo reusa o localId e a intenção válida', () async {
      final h = _Harness();
      var failPut = true;
      h.repo.onUpload = (url, _, _) async {
        if (url == 'up/41' && failPut) return const Err(NetworkFailure());
        return const Ok(null);
      };
      await h.capture();
      final upload = h.controller.uploads.single;
      expect(upload.status, PhotoUploadStatus.failed);
      expect(upload.canRetry, isTrue);
      expect(h.controller.failedCount, 1);

      failPut = false;
      h.repo.calls.clear();
      await h.controller.retry(upload.localId);

      expect(h.repo.calls, [
        'put:up/41',
        'put:thumb/41',
        'confirm:41',
        'forget:local-1',
      ]);
      expect(h.controller.uploads, isEmpty);
    });

    test('falha na intenção: a retentativa manda o mesmo localId', () async {
      final h = _Harness();
      var fail = true;
      h.repo.onCreateIntent = (_, _) async =>
          fail ? const Err(NetworkFailure()) : Ok(_intent(41));
      await h.capture();
      fail = false;
      await h.controller.retry(h.controller.uploads.single.localId);

      expect(h.repo.intentCalls.map((c) => c.localUploadId), [
        'local-1',
        'local-1',
      ]);
      expect(h.controller.uploads, isEmpty);
    });

    test('403 (URL vencida): nova intenção na retentativa, pendente antiga '
        'cancelada antes', () async {
      final h = _Harness();
      var expire = true;
      h.repo.onUpload = (url, _, _) async {
        if (url == 'up/41' && expire) return const Err(_expired);
        return const Ok(null);
      };
      await h.capture();
      expect(h.controller.uploads.single.canRetry, isTrue);

      expire = false;
      h.repo.calls.clear();
      await h.controller.retry('local-1');

      expect(h.repo.calls, [
        'forget:local-1',
        'delete:41',
        'intent',
        'put:up/42',
        'put:thumb/42',
        'confirm:42',
        'forget:local-1',
      ]);
    });

    test('depois de expiresAt a retentativa cria outra intenção', () async {
      final h = _Harness();
      var fail = true;
      h.repo.onUpload = (url, _, _) async =>
          fail ? const Err(NetworkFailure()) : const Ok(null);
      await h.capture();

      fail = false;
      h.now = _t0.add(const Duration(minutes: 11));
      h.repo.calls.clear();
      await h.controller.retry('local-1');

      expect(h.repo.calls.take(3), ['forget:local-1', 'delete:41', 'intent']);
      expect(h.repo.calls, contains('confirm:42'));
    });

    test(
      'confirmação 422 (envio inválido): reenvia os dois arquivos',
      () async {
        final h = _Harness();
        var invalid = true;
        h.repo.onConfirm = (photoId) async => invalid
            ? const Err(
                ValidationFailure(
                  message: 'x',
                  code: PhotoErrorCode.uploadInvalid,
                  statusCode: 422,
                ),
              )
            : Ok(buildPhoto(id: photoId));
        final messages = recordMessages(h.controller);
        await h.capture();
        expect(h.controller.uploads.single.canRetry, isTrue);
        expect(
          messages.single,
          isUiError('O envio da foto não foi concluído. Tente de novo.'),
        );

        invalid = false;
        h.repo.calls.clear();
        await h.controller.retry('local-1');
        expect(h.repo.calls, [
          'put:up/41',
          'put:thumb/41',
          'confirm:41',
          'forget:local-1',
        ]);
      },
    );

    test('DELETE do descarte falha: a vaga continua ocupada e o descarte '
        'pode ser refeito', () async {
      final h = _Harness();
      h.repo.onUpload = (_, _, _) async => const Err(NetworkFailure());
      await h.capture();
      final delete = Completer<Result<void>>();
      h.repo.onDelete = (_, _, _) => delete.future;
      final messages = recordMessages(h.controller);

      final discarding = h.controller.discard('local-1');
      await pumpEventQueue();
      expect(h.controller.uploads.single.status, PhotoUploadStatus.discarding);
      expect(h.controller.pendingCount, 1, reason: 'servidor ainda conta');
      delete.complete(const Err(NetworkFailure()));
      await discarding;

      expect(h.controller.uploads.single.status, PhotoUploadStatus.failed);
      expect(h.controller.pendingCount, 1);
      expect(
        messages.last,
        isUiError(OrderPhotoUploadsController.discardFailedFallback),
      );

      h.repo.onDelete = null;
      await h.controller.discard('local-1');
      expect(h.controller.uploads, isEmpty);
      expect(h.controller.pendingCount, 0);
      expect(h.repo.deleteCalls, hasLength(2));
    });

    test('descartar cancela a foto pendente (DELETE)', () async {
      final h = _Harness();
      h.repo.onUpload = (_, _, _) async => const Err(NetworkFailure());
      await h.capture(technicianId: 7);

      await h.controller.discard('local-1');

      expect(h.repo.deleteCalls.single, (photoId: 41, technicianId: 7));
      expect(h.controller.uploads, isEmpty);
    });
  });

  group('mensagens', () {
    test('409 limite: mensagem em pt-BR e nada fica na tela', () async {
      final h = _Harness();
      h.repo.onCreateIntent = (_, _) async => const Err(
        ConflictFailure(
          message: 'limit',
          code: PhotoErrorCode.limitReached,
          statusCode: 409,
        ),
      );
      final messages = recordMessages(h.controller);

      await h.capture();

      expect(messages.single, isUiError('Esta OS já tem 8 fotos.'));
      expect(h.controller.uploads, isEmpty);
      expect(h.repo.deleteCalls, isEmpty);
    });

    test('409 OS encerrada: mensagem em pt-BR', () async {
      final h = _Harness();
      h.repo.onCreateIntent = (_, _) async => const Err(
        ConflictFailure(
          message: 'closed',
          code: PhotoErrorCode.orderClosed,
          statusCode: 409,
        ),
      );
      final messages = recordMessages(h.controller);

      await h.capture();

      expect(
        messages.single,
        isUiError('Esta OS está encerrada e não aceita fotos novas.'),
      );
    });

    test('502 já mostrado pelo interceptor: sem segundo aviso', () async {
      final h = _Harness();
      h.repo.onCreateIntent = (_, _) async =>
          const Err(ServerFailure(statusCode: 502, shownGlobally: true));
      final messages = recordMessages(h.controller);

      await h.capture();

      expect(messages, isEmpty);
      expect(h.controller.uploads.single.canRetry, isTrue);
      expect(
        h.controller.uploads.single.errorMessage,
        'Serviço de fotos indisponível. Tente de novo em instantes.',
      );
    });

    test('foto grande demais: desiste antes da intenção', () async {
      final h = _Harness();
      final encoder = FakePhotoImageEncoder(
        sizeFor: (_, _, _) => PhotoCompressor.maxBytes + 1,
      );
      final controller = OrderPhotoUploadsController(
        orderId: 1,
        repository: h.repo,
        capture: PhotoCapture(
          picker: h.picker,
          compressor: PhotoCompressor(encoder),
        ),
        clock: () => _t0,
        localIdGenerator: () => 'x',
      );
      addTearDown(controller.dispose);
      final messages = recordMessages(controller);

      await controller.capture(
        source: PhotoSource.gallery,
        category: PhotoCategory.entrada,
        technicianId: 3,
      );

      expect(messages.single, isA<UiError>());
      expect(h.repo.intentCalls, isEmpty);
      expect(controller.uploads, isEmpty);
      expect(h.picker.discarded, 1);
    });

    test('câmera sem permissão: aviso, sem envio', () async {
      final h = _Harness();
      h.picker.onPick = (_) async => throw const PhotoAccessDeniedException();
      final messages = recordMessages(h.controller);

      await h.capture();

      expect(messages.single, isUiError(PhotoAccessDeniedException.message));
      expect(h.repo.intentCalls, isEmpty);
    });
  });

  group('página descartada', () {
    test('volta da câmera depois do dispose: descarta, sem intenção', () async {
      final h = _Harness();
      final camera = Completer<PickedPhoto?>();
      h.picker.onPick = (_) => camera.future;

      final done = h.capture();
      h.controller.dispose();
      camera.complete(h.picker.photo());
      await done;

      expect(h.picker.discarded, 1);
      expect(h.repo.intentCalls, isEmpty);
    });

    test('página sai durante a compressão: sem intenção, original '
        'apagado', () async {
      final gate = Completer<void>();
      final repo = FakeServiceOrderPhotoRepository();
      final picker = FakePhotoPicker();
      final controller = OrderPhotoUploadsController(
        orderId: 1,
        repository: repo,
        capture: PhotoCapture(
          picker: picker,
          compressor: PhotoCompressor(FakePhotoImageEncoder(gate: gate.future)),
        ),
        clock: () => _t0,
        localIdGenerator: () => 'x',
      );

      final done = controller.capture(
        source: PhotoSource.camera,
        category: PhotoCategory.entrada,
        technicianId: 3,
      );
      await pumpEventQueue();
      expect(controller.uploads.single.status, PhotoUploadStatus.preparing);
      controller.dispose();
      gate.complete();
      await done;

      expect(repo.intentCalls, isEmpty);
      expect(repo.deleteCalls, isEmpty);
      expect(picker.discarded, 1);
    });

    test('envio com falha na saída: a pendente é cancelada', () async {
      final h = _Harness();
      h.repo.onUpload = (_, _, _) async => const Err(NetworkFailure());
      await h.capture();

      h.controller.dispose();
      await pumpEventQueue();

      expect(h.repo.deleteCalls.single.photoId, 41);
    });

    test('envio que falha depois do dispose cancela a pendente', () async {
      final h = _Harness();
      final put = Completer<Result<void>>();
      h.repo.onUpload = (_, _, _) => put.future;

      final done = h.capture();
      await pumpEventQueue();
      h.controller.dispose();
      put.complete(const Err(NetworkFailure()));
      await done;
      await pumpEventQueue();

      expect(h.repo.deleteCalls.single.photoId, 41);
    });
  });

  group('foto perdida (Android fechou o app)', () {
    test('apaga o arquivo e avisa, sem enviar; só uma vez', () async {
      final h = _Harness();
      h.picker.hasLost = true;
      final messages = recordMessages(h.controller);

      await h.controller.recoverLostCapture();
      await h.controller.recoverLostCapture();

      expect(h.picker.lostChecks, 1);
      expect(h.picker.discarded, 1);
      expect(
        messages.single,
        isUiError(OrderPhotoUploadsController.lostCaptureMessage),
      );
      expect(h.repo.intentCalls, isEmpty);
    });

    test('sem foto perdida: nada', () async {
      final h = _Harness();
      final messages = recordMessages(h.controller);

      await h.controller.recoverLostCapture();

      expect(messages, isEmpty);
    });
  });
}
