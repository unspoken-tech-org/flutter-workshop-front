import 'dart:convert';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_flow.dart';
import 'package:flutter_workshop_front/repositories/label_scan/label_scan_repository.dart';
import 'package:flutter_workshop_front/services/label_scan/label_scan_service.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/fake_label_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_image_processor.dart';
import 'package:image/image.dart' as img;

bool _contains(List<int> haystack, List<int> needle) {
  for (var i = 0; i + needle.length <= haystack.length; i++) {
    var ok = true;
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) {
        ok = false;
        break;
      }
    }
    if (ok) return true;
  }
  return false;
}

void main() {
  AppConfig config({required bool release, bool fake = true}) =>
      AppConfig.fromValues(
        baseUrl: 'https://api.test',
        isReleaseMode: release,
        fakeLabelCamera: fake,
        fakeLabelFixture: 'blurry',
      );

  test('hook só liga fora de release com o dart-define', () {
    expect(config(release: false).fakeLabelCamera, isTrue);
    expect(config(release: false).fakeLabelFixture, 'BLURRY');
    expect(config(release: true).fakeLabelCamera, isFalse);
    expect(config(release: false, fake: false).fakeLabelCamera, isFalse);
    expect(
      AppConfig.fromValues(
        baseUrl: 'https://api.test',
        isReleaseMode: false,
      ).fakeLabelFixture,
      'FULL',
    );
  });

  test('LabelScanSetup usa a câmera fake só com o hook', () {
    final repo = LabelScanRepository(LabelScanService(ApiClient(Dio())));
    final fake = LabelScanSetup.create(repo, config(release: false));
    expect(fake.fakeCamera, isTrue);
    expect(fake.buttonVisible, isTrue);
    expect(fake.cameraFactory(), isA<FakeLabelCamera>());
    final real = LabelScanSetup.create(repo, config(release: true));
    expect(real.fakeCamera, isFalse);
    expect(real.processor, isNot(isA<FakeLabelImageProcessor>()));
  });

  for (final key in ['FULL', 'EMPTY', 'BLURRY', 'UNAVAILABLE']) {
    test(
      'câmera fake + processador entregam JPEG válido com marcador $key',
      () async {
        final camera = FakeLabelCamera(fixture: key);
        await camera.start();
        final original = await camera.capture();
        final capture = await const FakeLabelImageProcessor().process(
          LabelCropRequest(
            original: original,
            previewSize: const Size(400, 800),
            viewfinder: const Rect.fromLTWH(20, 300, 360, 225),
          ),
        );
        final bytes = capture.bytes;
        expect(capture.mediaType, 'image/jpeg');
        expect(bytes.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
        expect(img.decodeJpg(bytes), isNotNull);
        expect(
          _contains(bytes, ascii.encode('WORKSHOP_LABEL_FIXTURE:$key')),
          isTrue,
        );
        expect(bytes.length, lessThan(921600));
      },
    );
  }

  test('injectJpegComment recusa não-JPEG', () {
    expect(
      () => injectJpegComment(ascii.encode('RIFF....WEBP'), 'x'),
      throwsArgumentError,
    );
  });
}
