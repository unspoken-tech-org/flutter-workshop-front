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
  /// Taps the first visible native text matching [pattern] (the Android
  /// selector has no regex), waiting up to 20s for it.
  Future<void> tapSettingsText(AppTester app, RegExp pattern) async {
    final android = app.$.platform.android;
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    while (true) {
      final views = [...(await android.getNativeViews(null)).roots];
      String? match;
      while (views.isNotEmpty && match == null) {
        final view = views.removeLast();
        final text = view.text;
        if (text != null && pattern.hasMatch(text)) match = text;
        views.addAll(view.children);
      }
      if (match != null) {
        await android.tap(AndroidSelector(text: match));
        return;
      }
      if (DateTime.now().isAfter(deadline)) {
        throw TestFailure('no native text matching $pattern');
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  }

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
    // The settings speak the device language: English or Portuguese.
    await tapSettingsText(app, RegExp(r'^(Permissions|Permissões)$'));
    await tapSettingsText(app, RegExp(r'^(Camera|Câmera)$'));
    await tapSettingsText(app, RegExp(r'while using|durante o uso'));
    // Back to the app, whatever the depth of the settings: the scanner checks
    // the permission again on resume.
    await app.$.platform.mobile.openApp();
    await app.waitFor(app.id('qrScanner.openSettings'), present: false);
    await app.see(app.id('qrScanner.torch'));
  });
}
