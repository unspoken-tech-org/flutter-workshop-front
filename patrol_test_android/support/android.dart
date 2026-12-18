import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/services/label_scan/label_scan_service.dart';

import '../../patrol_test/support/app_tester.dart';

export '../../patrol_test/support/app_tester.dart';
export '../../patrol_test/support/scenario.dart';

/// Native Android steps (WORKS-172): real camera (`virtualscene`), real
/// `permission_handler` dialogs, real compression and real orientation.
/// The app runs with every `WORKSHOP_FAKE_LABEL_*` flag off.
extension Android on AppTester {
  /// Waits up to [timeout] until [finder] matches ([present]) or not.
  Future<void> waitFor(
    Finder finder, {
    bool present = true,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    bool matches() {
      try {
        return finder.evaluate().isNotEmpty;
      } on Object {
        return false;
      }
    }

    final deadline = DateTime.now().add(timeout);
    while (matches() != present) {
      if (DateTime.now().isAfter(deadline)) {
        throw TestFailure(
          '${present ? 'Not found' : 'Still on screen'} after '
          '${timeout.inSeconds}s: $finder',
        );
      }
      await $.pump(const Duration(milliseconds: 200));
    }
  }

  /// Whether the system camera permission dialog shows up within [timeout].
  Future<bool> permissionDialogShown({
    Duration timeout = const Duration(seconds: 8),
  }) => $.platform.mobile.isPermissionDialogVisible(timeout: timeout);

  /// Grants the camera "while using the app" when Android asks.
  Future<void> allowCameraIfAsked() async {
    if (await permissionDialogShown()) {
      await $.platform.mobile.grantPermissionWhenInUse();
    }
    await $.pump(const Duration(milliseconds: 500));
  }

  /// Makes the API `FakeLabelExtractor` answer [fixture] for the next scans
  /// (`X-Workshop-Label-Fixture`): the real compression drops the JPEG
  /// comment, so the header is the only way to pick it.
  void useFixture(String? fixture) =>
      LabelScanService.e2eLabelFixtureOverride = fixture;

  /// Opens the new device form of [customerId] (found by [customerName]) on
  /// the phone layout, whose title differs from the desktop one.
  Future<void> openNewDeviceForm(String customerName, String customerId) async {
    await tapId('home.newOrder');
    await waitFor(
      id('newOrder.customerSearch'),
      timeout: const Duration(seconds: 20),
    );
    await type('newOrder.customerSearch', customerName);
    await tapId('newOrder.customerCard.$customerId');
    await tapId('newOrder.openNewDeviceForm');
    await see(id('newOrder.scanLabel'));
  }

  /// Opens the real camera from the new device form, granting the permission.
  Future<void> openNativeCamera() async {
    await tapId('newOrder.scanLabel');
    await allowCameraIfAsked();
    await waitFor(id('labelCamera.shutter'));
    // The plugin preview takes a moment to stream on the emulator.
    await waitFor(id('labelCamera.preview'));
    await $.pump(const Duration(seconds: 1));
  }

  /// Takes the photo with the real camera: capture, real compression and the
  /// multipart upload, until the reading dialog closes.
  Future<void> shootLabel() async {
    await tapId('labelCamera.shutter');
    await waitFor(id('labelCamera.shutter'), present: false);
    await waitFor(id('labelScan.reading'), present: false);
  }

  /// Logical size of the window.
  Size get logicalSize =>
      $.tester.view.physicalSize / $.tester.view.devicePixelRatio;

  /// Rotates the real activity (an Android configuration change) and waits
  /// for the new metrics.
  Future<void> rotate({required bool landscape}) async {
    await SystemChrome.setPreferredOrientations([
      landscape
          ? DeviceOrientation.landscapeLeft
          : DeviceOrientation.portraitUp,
    ]);
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    while ((logicalSize.width > logicalSize.height) != landscape) {
      if (DateTime.now().isAfter(deadline)) {
        throw TestFailure('orientation did not change: $logicalSize');
      }
      await $.pump(const Duration(milliseconds: 200));
    }
    await $.pump(const Duration(seconds: 1));
  }

  /// Collects framework errors (and still reports them) until the returned
  /// callback restores the previous handler.
  VoidCallback collectErrors(List<String> errors) {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details.exceptionAsString());
      previous?.call(details);
    };
    return () => FlutterError.onError = previous;
  }
}
