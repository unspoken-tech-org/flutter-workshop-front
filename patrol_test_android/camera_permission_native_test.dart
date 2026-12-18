import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

import 'support/android.dart';

/// WORKS-172 (3/5): the real camera permission (`permission_handler`) with
/// the Android system dialogs on the QR scanner: a temporary denial shows
/// the message and "try again"; denying again makes it permanent (Android
/// 11+), which offers the system settings; granting there recovers the
/// camera when the app resumes. Each test starts with clean app data, so the
/// permission is not granted yet.
void main() {
  Future<void> openScanner(AppTester app) async {
    await app.tapId('home.viewAllOrders');
    await app.tapId('ordersList.readQrButton');
  }

  appTest('a temporary denial can be retried and granted', (app) async {
    await openScanner(app);
    expect(await app.permissionDialogShown(), isTrue);
    await app.$.platform.mobile.denyPermission();
    await app.waitFor(app.id('qrScanner.permissionDenied'));
    await app.see(app.id('qrScanner.retryPermission'));

    await app.tapId('qrScanner.retryPermission');
    expect(await app.permissionDialogShown(), isTrue);
    await app.$.platform.mobile.grantPermissionWhenInUse();
    await app.waitFor(app.id('qrScanner.permissionDenied'), present: false);
    await app.see(app.id('qrScanner.torch'));
  });

  appTest('a permanent denial opens the settings and recovers', (app) async {
    await openScanner(app);
    expect(await app.permissionDialogShown(), isTrue);
    await app.$.platform.mobile.denyPermission();
    await app.tapId('qrScanner.retryPermission');
    expect(await app.permissionDialogShown(), isTrue);
    await app.$.platform.mobile.denyPermission();

    // Android does not ask a third time: only the settings are left.
    await app.waitFor(app.id('qrScanner.openSettings'));
    app.absent(app.id('qrScanner.retryPermission'));

    await app.tapId('qrScanner.openSettings');
    final android = app.$.platform.android;
    await android.tap(
      const AndroidSelector(text: 'Permissions'),
      timeout: const Duration(seconds: 20),
    );
    await android.tap(const AndroidSelector(text: 'Camera'));
    await android.tap(
      const AndroidSelector(textContains: 'only while using the app'),
    );
    // Back to the app: the scanner checks the permission again on resume.
    await android.pressBack();
    await android.pressBack();
    await android.pressBack();
    await app.waitFor(app.id('qrScanner.openSettings'), present: false);
    await app.see(app.id('qrScanner.torch'));
  });
}
