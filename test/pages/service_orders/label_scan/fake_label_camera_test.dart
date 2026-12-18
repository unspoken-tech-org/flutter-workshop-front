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
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_image_processor.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/camera_permission_gate.dart';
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
  AppConfig config({
    required bool release,
    bool fake = true,
    bool? fakeProcessor,
    bool? fakePermission,
  }) => AppConfig.fromValues(
    baseUrl: 'https://api.test',
    isReleaseMode: release,
    fakeLabelCamera: fake,
    fakeLabelFixture: 'blurry',
    fakeLabelProcessor: fakeProcessor,
    fakeCameraPermission: fakePermission,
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

  test('LabelScanSetup usa tudo real sem os defines', () {
    final repo = LabelScanRepository(LabelScanService(ApiClient(Dio())));
    final setup = LabelScanSetup.create(
      repo,
      config(release: false, fake: false),
    );
    expect(setup.fakeCamera, isFalse);
    expect(setup.cameraFactory(), isA<PluginLabelCamera>());
    expect(setup.permissionGate, isA<PermissionHandlerCameraGate>());
    expect(setup.processor, isNot(isA<FakeLabelImageProcessor>()));
  });

  test('só WORKSHOP_FAKE_LABEL_CAMERA continua igual ao Patrol Linux', () {
    final repo = LabelScanRepository(LabelScanService(ApiClient(Dio())));
    final setup = LabelScanSetup.create(repo, config(release: false));
    expect(setup.fakeCamera, isTrue);
    expect(setup.buttonVisible, isTrue);
    expect(setup.cameraFactory(), isA<FakeLabelCamera>());
    expect(setup.permissionGate, isA<GrantedCameraPermissionGate>());
    expect(setup.processor, isA<FakeLabelImageProcessor>());
  });

  test('câmera fake com processador e permissão reais', () {
    final repo = LabelScanRepository(LabelScanService(ApiClient(Dio())));
    final setup = LabelScanSetup.create(
      repo,
      config(release: false, fakeProcessor: false, fakePermission: false),
    );
    expect(setup.fakeCamera, isTrue);
    expect(setup.cameraFactory(), isA<FakeLabelCamera>());
    expect(setup.permissionGate, isA<PermissionHandlerCameraGate>());
    expect(setup.processor, isNot(isA<FakeLabelImageProcessor>()));
  });

  test('só processador fake mantém câmera e permissão reais', () {
    final repo = LabelScanRepository(LabelScanService(ApiClient(Dio())));
    final setup = LabelScanSetup.create(
      repo,
      config(release: false, fake: false, fakeProcessor: true),
    );
    expect(setup.fakeCamera, isFalse);
    expect(setup.cameraFactory(), isA<PluginLabelCamera>());
    expect(setup.permissionGate, isA<PermissionHandlerCameraGate>());
    expect(setup.processor, isA<FakeLabelImageProcessor>());
  });

  test('só permissão fake mantém câmera e processador reais', () {
    final repo = LabelScanRepository(LabelScanService(ApiClient(Dio())));
    final setup = LabelScanSetup.create(
      repo,
      config(release: false, fake: false, fakePermission: true),
    );
    expect(setup.fakeCamera, isFalse);
    expect(setup.cameraFactory(), isA<PluginLabelCamera>());
    expect(setup.permissionGate, isA<GrantedCameraPermissionGate>());
    expect(setup.processor, isNot(isA<FakeLabelImageProcessor>()));
  });

  test('em release tudo fica real mesmo com defines ligados', () {
    final repo = LabelScanRepository(LabelScanService(ApiClient(Dio())));
    final setup = LabelScanSetup.create(
      repo,
      config(release: true, fakeProcessor: true, fakePermission: true),
    );
    expect(setup.fakeCamera, isFalse);
    expect(setup.cameraFactory(), isA<PluginLabelCamera>());
    expect(setup.permissionGate, isA<PermissionHandlerCameraGate>());
    expect(setup.processor, isNot(isA<FakeLabelImageProcessor>()));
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
