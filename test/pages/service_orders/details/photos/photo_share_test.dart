import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/photo_share.dart';

import '../../../../support/fixtures/service_order_photo_list_fixture.dart';

class _FakeSharer implements PhotoSharer {
  final gate = Completer<void>();
  bool fail = false;
  Object? shareError;
  int downloads = 0;
  final shares = <List<String>>[];

  @override
  Future<List<String>?> download(List<PhotoShareItem> items) async {
    downloads++;
    await gate.future;
    return fail ? null : [for (final i in items) i.filename];
  }

  @override
  Future<void> share(List<String> paths) async {
    if (shareError case final e?) throw e;
    shares.add(paths);
  }
}

void main() {
  group('photoShareFilename', () {
    test('posição dentro da categoria, como a API', () {
      final photos = samplePhotos();
      expect(
        photoShareFilename(orderId: 9, photos: photos, photo: photos[4]),
        'OS-9-DEFEITO-2.webp',
      );
      expect(
        photoShareFilename(
          orderId: 9,
          photos: photos,
          photo: buildPhoto(id: 999, category: PhotoCategory.pronto),
        ),
        'OS-9-PRONTO-1.webp',
      );
    });
  });

  group('PhotoShareController.share', () {
    test('segunda chamada em andamento é ignorada', () async {
      final sharer = _FakeSharer();
      final controller = PhotoShareController(sharer: sharer);
      addTearDown(controller.dispose);
      final item = (photo: buildPhoto(id: 1), filename: 'a.webp');

      final first = controller.share([item]);
      expect(controller.isSharing, isTrue);
      expect(await controller.share([item]), isNull);
      sharer.gate.complete();

      expect(await first, isTrue);
      expect(controller.isSharing, isFalse);
      expect(sharer.downloads, 1);
      expect(sharer.shares, [
        ['a.webp'],
      ]);
    });

    test('download falho devolve false e não abre o menu', () async {
      final sharer = _FakeSharer()..fail = true;
      final controller = PhotoShareController(sharer: sharer);
      addTearDown(controller.dispose);
      sharer.gate.complete();

      final ok = await controller.share([
        (photo: buildPhoto(id: 1), filename: 'a.webp'),
      ]);

      expect(ok, isFalse);
      expect(sharer.shares, isEmpty);
      expect(controller.isSharing, isFalse);
    });

    test('erro do menu (share_plus) vira false, sem exceção solta', () async {
      final sharer = _FakeSharer()..shareError = StateError('x');
      final controller = PhotoShareController(sharer: sharer);
      addTearDown(controller.dispose);
      sharer.gate.complete();

      final ok = await controller.share([
        (photo: buildPhoto(id: 1), filename: 'a.webp'),
      ]);

      expect(ok, isFalse);
      expect(controller.isSharing, isFalse);
    });

    test('tela descartada durante o download: não abre o menu', () async {
      final sharer = _FakeSharer();
      final controller = PhotoShareController(sharer: sharer);
      final pending = controller.share([
        (photo: buildPhoto(id: 1), filename: 'a.webp'),
      ]);

      controller.dispose();
      sharer.gate.complete();
      await pending;

      expect(sharer.downloads, 1);
      expect(sharer.shares, isEmpty);
    });
  });

  group('PlatformPhotoSharer.clean', () {
    test('apaga a pasta photo_share inteira, sobras inclusive', () async {
      final cache = await Directory.systemTemp.createTemp('share_test');
      addTearDown(() => cache.delete(recursive: true));
      final sharer = PlatformPhotoSharer(cacheDir: () async => cache);
      final dir = await sharer.shareDirectory();
      final stale = File('${dir.path}/old/OS-1-ENTRADA-1.webp');
      await stale.create(recursive: true);

      await sharer.clean();

      expect(await dir.exists(), isFalse);
      expect(await cache.exists(), isTrue);
    });
  });
}
