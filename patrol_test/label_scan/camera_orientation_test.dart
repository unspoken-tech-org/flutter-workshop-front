import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/label_scan.dart';
import '../support/scenario.dart';

/// A1 (WORKS-167): the label camera allows landscape, has no overflow in
/// either orientation and puts the app back in portrait when it closes.
void main() {
  appTest('the label camera works in portrait and landscape', (app) async {
    final view = app.$.tester.view;
    final messenger = app.$.tester.binding.defaultBinaryMessenger;
    final orientations = <List<String>>[];
    final errors = <String>[];
    final appOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details.exceptionAsString());
      appOnError?.call(details);
    };
    // Only the orientation calls; the Linux embedder ignores them anyway.
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setPreferredOrientations') {
        orientations.add((call.arguments as List).cast<String>());
      }
      return null;
    });
    try {
      await app.openNewDeviceForm('Otto Etiqueta', Scenario.lsCameraCustomer);
      await app.openLabelCamera();
      expect(orientations.last, [
        'DeviceOrientation.portraitUp',
        'DeviceOrientation.landscapeLeft',
        'DeviceOrientation.landscapeRight',
      ]);

      for (final size in const [Size(420, 860), Size(900, 420)]) {
        view
          ..devicePixelRatio = 1
          ..physicalSize = size;
        await app.$.pump(const Duration(milliseconds: 500));
        for (final element in [
          'labelCamera.viewfinder',
          'labelCamera.shutter',
          'labelCamera.close',
          'labelCamera.torch',
          'labelCamera.fillManually',
        ]) {
          await app.see(app.id(element));
        }
      }
      expect(
        errors.where((e) => e.contains('overflowed')),
        isEmpty,
        reason: 'layout overflow in the camera',
      );

      await app.tapId('labelCamera.close');
      await app.gone(app.id('labelCamera.shutter'));
      expect(orientations.last, ['DeviceOrientation.portraitUp']);
      await app.see(app.id('newOrder.scanLabel'));
    } finally {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      FlutterError.onError = appOnError;
      view
        ..resetPhysicalSize()
        ..resetDevicePixelRatio();
    }
  });
}
