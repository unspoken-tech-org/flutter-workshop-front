import 'package:flutter_test/flutter_test.dart';

import 'support/android.dart';

/// WORKS-172 (5/5): the real QR scanner (`mobile_scanner` on the emulator
/// camera) survives the Android lifecycle: the app goes to the background
/// (home) and comes back (openApp) with the camera restarted, no framework
/// error and a responsive UI (the order number sheet opens the order).
void main() {
  appTest('the QR scanner survives background and resume', (app) async {
    final errors = <String>[];
    final restore = app.collectErrors(errors);
    try {
      await app.tapId('home.viewAllOrders');
      await app.tapId('ordersList.readQrButton');
      await app.allowCameraIfAsked();
      await app.waitFor(app.id('qrScanner.torch'));

      for (var round = 0; round < 2; round++) {
        await app.$.platform.mobile.pressHome();
        await app.$.pump(const Duration(seconds: 2));
        await app.$.platform.mobile.openApp();
        await app.$.pump(const Duration(seconds: 2));
        await app.waitFor(app.id('qrScanner.torch'));
        app.absent(app.id('qrScanner.permissionDenied'));
      }

      // The UI still answers: type the order number and open it.
      await app.tapId('qrScanner.typeNumber');
      await app.type('qrScanner.numberDialog.input', Scenario.fotosOrder);
      await app.tapId('qrScanner.numberDialog.open');
      await app.waitFor(app.id('orderDetails.photos.counter'));
      expect(errors, isEmpty);
    } finally {
      restore();
    }
  });
}
