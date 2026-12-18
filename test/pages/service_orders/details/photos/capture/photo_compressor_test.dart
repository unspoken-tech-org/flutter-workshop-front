import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';

import '../../../../../support/fakes/fake_photo_capture.dart';

final _original = Uint8List(10);
const _mb2 = PhotoCompressor.maxBytes;

void main() {
  group('tamanho', () {
    test('foto com lado maior 1600 px e miniatura com 320 px', () async {
      final encoder = FakePhotoImageEncoder(
        sourceWidth: 4000,
        sourceHeight: 3000,
      );
      final photo = await PhotoCompressor(encoder).compress(_original);

      // 3000 * 1600 / 4000 = 1200; 3000 * 320 / 4000 = 240.
      expect(encoder.encodes.map((e) => e.shortSide), [1200, 240]);
      expect(photo.width, 1600);
      expect(photo.height, 1200);
      expect(photo.bytes.length, 1000 + 1200);
      expect(photo.thumbnail.length, 1000 + 240);
    });

    test('retrato (EXIF girado) dá o mesmo lado menor', () async {
      final encoder = FakePhotoImageEncoder(
        sourceWidth: 3000,
        sourceHeight: 4000,
      );
      final photo = await PhotoCompressor(encoder).compress(_original);

      expect(encoder.encodes.first.shortSide, 1200);
      expect(photo.width, 1200);
      expect(photo.height, 1600);
    });

    test('foto pequena não é ampliada', () async {
      final encoder = FakePhotoImageEncoder(
        sourceWidth: 800,
        sourceHeight: 600,
      );
      final photo = await PhotoCompressor(encoder).compress(_original);

      expect(encoder.encodes.first.shortSide, 600);
      expect(photo.width, 800);
      expect(photo.height, 600);
    });
  });

  group('formato e qualidade', () {
    test('WebP q80, sem EXIF, foto e miniatura', () async {
      final encoder = FakePhotoImageEncoder();
      final photo = await PhotoCompressor(encoder).compress(_original);

      expect(photo.encoding, PhotoEncoding.webp);
      expect(photo.encoding.contentType, 'image/webp');
      expect(encoder.encodes.first.quality, 80);
      expect(
        encoder.encodes.every((e) => e.format == PhotoEncoding.webp),
        isTrue,
      );
      expect(encoder.encodes.every((e) => !e.keepExif), isTrue);
    });

    test('acima de 2 MB: q70, depois q60', () async {
      final encoder = FakePhotoImageEncoder(
        sizeFor: (shortSide, quality, _) =>
            shortSide < 400 ? 5000 : (quality > 60 ? _mb2 + 1 : _mb2),
      );
      final photo = await PhotoCompressor(encoder).compress(_original);

      expect(encoder.encodes.map((e) => e.quality), [80, 70, 60, 70]);
      expect(photo.bytes.length, _mb2);
    });

    test('ainda acima de 2 MB em q60: desiste com mensagem', () async {
      final encoder = FakePhotoImageEncoder(sizeFor: (_, _, _) => _mb2 + 1);

      await expectLater(
        PhotoCompressor(encoder).compress(_original),
        throwsA(
          isA<PhotoCompressionException>().having(
            (e) => e.message,
            'message',
            contains('mais de 2 MB'),
          ),
        ),
      );
      expect(
        encoder.encodes.map((e) => (e.format, e.quality)),
        // A mesma escada em JPEG não é tentada: o tamanho não é o formato.
        [
          (PhotoEncoding.webp, 80),
          (PhotoEncoding.webp, 70),
          (PhotoEncoding.webp, 60),
        ],
      );
    });

    test('sem WebP no aparelho: foto e miniatura em JPEG', () async {
      final encoder = FakePhotoImageEncoder(webpSupported: false);
      final photo = await PhotoCompressor(encoder).compress(_original);

      expect(photo.encoding, PhotoEncoding.jpeg);
      expect(photo.encoding.contentType, 'image/jpeg');
      final jpeg = encoder.encodes.where((e) => e.format == PhotoEncoding.jpeg);
      expect(jpeg.map((e) => e.quality), [
        80,
        PhotoCompressor.thumbnailQuality,
      ]);
      expect(jpeg.every((e) => !e.keepExif), isTrue);
    });

    test('miniatura acima de 200 KB: mensagem própria', () async {
      final encoder = FakePhotoImageEncoder(
        sizeFor: (shortSide, _, _) =>
            shortSide < 400 ? PhotoCompressor.maxThumbnailBytes + 1 : 1000,
      );

      await expectLater(
        PhotoCompressor(encoder).compress(_original),
        throwsA(
          isA<PhotoCompressionException>().having(
            (e) => e.message,
            'message',
            PhotoCompressor.thumbnailTooLargeMessage,
          ),
        ),
      );
    });
  });

  group('perfil da etiqueta (compressImage)', () {
    const profile = PhotoCompressionProfile.labelScan;

    test('900 KiB, lado maior 1600 px e sem miniatura', () async {
      final encoder = FakePhotoImageEncoder();
      final image = await PhotoCompressor(
        encoder,
        profile: profile,
      ).compressImage(_original);

      expect(profile.maxBytes, 921600);
      expect(profile.maxSide, 1600);
      expect(encoder.encodes.map((e) => e.shortSide), [1200]);
      expect(encoder.encodes.single.keepExif, isFalse);
      expect(image.width, 1600);
      expect(image.encoding, PhotoEncoding.webp);
    });

    test('desce q80 → q70 → q60 até caber em 921600 bytes', () async {
      final encoder = FakePhotoImageEncoder(
        sizeFor: (_, quality, _) => quality == 60 ? 921600 : 921601,
      );
      final image = await PhotoCompressor(
        encoder,
        profile: profile,
      ).compressImage(_original);

      expect(encoder.encodes.map((e) => e.quality), [80, 70, 60]);
      expect(image.bytes.length, lessThanOrEqualTo(921600));
    });

    test('acima de 900 KiB em q60 desiste com a mensagem do perfil', () async {
      final encoder = FakePhotoImageEncoder(sizeFor: (_, _, _) => 921601);

      await expectLater(
        PhotoCompressor(encoder, profile: profile).compressImage(_original),
        throwsA(
          isA<PhotoCompressionException>().having(
            (e) => e.message,
            'message',
            profile.tooLargeMessage,
          ),
        ),
      );
      expect(encoder.encodes.map((e) => e.quality), [80, 70, 60]);
    });

    test('WebP indisponível: JPEG de reserva', () async {
      final encoder = FakePhotoImageEncoder(webpSupported: false);
      final image = await PhotoCompressor(
        encoder,
        profile: profile,
      ).compressImage(_original);

      expect(image.encoding, PhotoEncoding.jpeg);
      expect(image.encoding.contentType, 'image/jpeg');
    });

    test('o perfil padrão continua o da foto da OS (2 MB)', () {
      final compressor = PhotoCompressor(FakePhotoImageEncoder());

      expect(compressor.profile.maxBytes, PhotoCompressor.maxBytes);
      expect(
        compressor.profile.tooLargeMessage,
        PhotoCompressor.tooLargeMessage,
      );
    });
  });
}
