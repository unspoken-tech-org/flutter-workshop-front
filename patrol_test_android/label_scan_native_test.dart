import 'package:flutter_test/flutter_test.dart';

import 'support/android.dart';

/// WORKS-172 (1/5): label scan end to end on Android with the real camera
/// (`PluginLabelCamera` on the emulator `virtualscene`), the real
/// `flutter_image_compress` and the multipart upload to the API in
/// `mode=fake`. Each fixture is chosen per scan through
/// `X-Workshop-Label-Fixture`.
void main() {
  Future<void> scan(AppTester app, String fixture, List<String> errors) async {
    app.useFixture(fixture);
    await app.openNewDeviceForm('Lia Etiqueta', Scenario.lsReadCustomer);
    await app.openNativeCamera();
    await app.shootLabel();
    // `_discard` wipes the native (unmodifiable) buffer without throwing.
    expect(errors.where((e) => e.contains('UnsupportedError')), isEmpty);
  }

  void scanTest(
    String fixture,
    Future<void> Function(AppTester app) expectations,
  ) {
    appTest('real camera + compression read a $fixture label', (app) async {
      final errors = <String>[];
      final restore = app.collectErrors(errors);
      try {
        await scan(app, fixture, errors);
        await expectations(app);
      } finally {
        restore();
        app.useFixture(null);
      }
    });
  }

  scanTest('FULL', (app) async {
    await app.seeValue('newOrder.newDeviceBrand', 'Brastemp');
    await app.seeValue('newOrder.newDeviceModel', 'BRM54');
    await app.seeValue('newOrder.newDeviceSerial', 'SN-TESTE-0001');
    app.absent(app.id('labelScan.sampleOptIn'));
  });

  scanTest('LOW_CONFIDENCE', (app) async {
    await app.seeValue('newOrder.newDeviceBrand', 'Electrolux');
    await app.seeValue('newOrder.newDeviceModel', 'LEB20');
    await app.see(app.id('labelScan.lowConfidence.brand'));
  });

  scanTest('PARTIAL', (app) async {
    await app.seeValue('newOrder.newDeviceBrand', 'Brastemp');
    await app.seeValue('newOrder.newDeviceModel', '');
    app.absent(app.id('labelScan.sampleOptIn'));
  });

  scanTest('EMPTY', (app) async {
    await app.see(app.id('labelScan.sampleOptIn'));
    await app.tapId('labelScan.declineSample');
    await app.tapId('labelScan.fillManually');
    await app.waitFor(app.id('labelScan.fillManually'), present: false);
    await app.see(app.id('newOrder.scanLabel'));
    await app.seeValue('newOrder.newDeviceBrand', '');
  });

  scanTest('BLURRY', (app) async {
    await app.see(app.id('labelScan.sampleOptIn'));
    await app.see(app.id('labelScan.retakePhoto'));
    // The sample goes to the local S3 through `adb reverse tcp:7070`.
    await app.tapId('labelScan.saveSample');
    await app.waitFor(app.id('labelScan.sampleSaved'));
    app.absent(app.id('labelScan.sampleError'));
    await app.tapId('labelScan.fillManually');
    await app.waitFor(app.id('labelScan.fillManually'), present: false);
    await app.seeValue('newOrder.newDeviceType', '');
  });
}
