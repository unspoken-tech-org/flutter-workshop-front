import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_image_processor.dart';
import 'package:image/image.dart' as img;

import '../../../support/fakes/fake_photo_capture.dart';

/// JPEG 400x200 com EXIF "girar 90°" (orientação 6) e um GPS qualquer:
/// metade esquerda vermelha, direita azul.
Uint8List _rotatedJpeg() {
  final image = img.Image(width: 400, height: 200);
  for (final pixel in image) {
    final left = pixel.x < 200;
    pixel
      ..r = left ? 255 : 0
      ..g = 0
      ..b = left ? 0 : 255;
  }
  image.exif.imageIfd.orientation = 6;
  image.exif.gpsIfd['GPSLatitudeRef'] = img.IfdValueAscii('S');
  return img.encodeJpg(image, quality: 100);
}

void main() {
  group('cropToViewfinder', () {
    test('aplica o EXIF aos pixels antes de tirar os metadados', () {
      final original = _rotatedJpeg();
      expect(img.decodeJpgExif(original)!.imageIfd.orientation, 6);

      final out = cropToViewfinder(
        LabelCropRequest(
          original: original,
          previewSize: const Size(200, 400),
          viewfinder: const Rect.fromLTWH(0, 0, 200, 400),
        ),
      );

      final decoded = img.decodeJpg(out)!;
      // Girada: 400x200 vira 200x400 nos pixels.
      expect((decoded.width, decoded.height), (200, 400));
      // Vermelho (esquerda original) agora fica em cima.
      expect(decoded.getPixel(100, 50).r, greaterThan(200));
      expect(decoded.getPixel(100, 350).b, greaterThan(200));
      final exif = img.decodeJpgExif(out);
      expect(exif == null || exif.isEmpty, isTrue);
    });

    test('recorta só a moldura', () {
      final out = cropToViewfinder(
        LabelCropRequest(
          original: _rotatedJpeg(),
          previewSize: const Size(200, 400),
          viewfinder: const Rect.fromLTWH(0, 250, 200, 100),
        ),
      );

      final decoded = img.decodeJpg(out)!;
      expect((decoded.width, decoded.height), (200, 100));
      expect(decoded.getPixel(100, 50).b, greaterThan(200));
    });

    test('foto ilegível lança a mensagem de leitura', () {
      expect(
        () => cropToViewfinder(
          LabelCropRequest(
            original: Uint8List.fromList([1, 2, 3]),
            previewSize: const Size(100, 100),
            viewfinder: const Rect.fromLTWH(0, 0, 10, 10),
          ),
        ),
        throwsA(isA<PhotoCompressionException>()),
      );
    });
  });

  group('viewfinderToImageRect', () {
    test('prévia cover maior que a foto: escala e centraliza', () {
      // Foto 1000x2000 numa prévia 360x640: escala 0,36 cobre a largura e
      // sobra (720 - 640) / 2 = 40 px em cima e embaixo.
      final rect = viewfinderToImageRect(
        imageSize: const Size(1000, 2000),
        previewSize: const Size(360, 640),
        viewfinder: const Rect.fromLTWH(18, 200, 324, 202.5),
      );

      expect(rect.left, closeTo(50, 0.01));
      expect(rect.top, closeTo(666.67, 0.01));
      expect(rect.width, closeTo(900, 0.01));
      expect(rect.height, closeTo(562.5, 0.01));
    });

    test('moldura fora da foto volta para a foto inteira', () {
      final rect = viewfinderToImageRect(
        imageSize: const Size(100, 100),
        previewSize: const Size(100, 100),
        viewfinder: const Rect.fromLTWH(500, 500, 10, 10),
      );

      expect(rect, const Rect.fromLTWH(0, 0, 100, 100));
    });
  });

  group('LabelImageProcessor', () {
    final request = LabelCropRequest(
      original: Uint8List(10),
      previewSize: const Size(100, 100),
      viewfinder: const Rect.fromLTWH(0, 0, 10, 10),
    );

    test('recorta, comprime no perfil da etiqueta e devolve o tipo', () async {
      final encoder = FakePhotoImageEncoder();
      final processor = LabelImageProcessor(
        PhotoCompressor(encoder, profile: PhotoCompressionProfile.labelScan),
        cropper: (_) async => Uint8List(5),
      );

      final capture = await processor.process(request);

      expect(capture.mediaType, 'image/webp');
      expect(capture.bytes.length, lessThanOrEqualTo(921600));
      // Sem miniatura: um único encode.
      expect(encoder.encodes, hasLength(1));
    });

    test('falha inesperada do recorte vira mensagem de leitura', () async {
      final processor = LabelImageProcessor(
        PhotoCompressor(FakePhotoImageEncoder()),
        cropper: (_) async => throw StateError('isolate'),
      );

      await expectLater(
        processor.process(request),
        throwsA(
          isA<PhotoCompressionException>().having(
            (e) => e.message,
            'message',
            PhotoCompressor.unreadableMessage,
          ),
        ),
      );
    });
  });
}
