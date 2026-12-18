import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/device_step_section.dart';

import 'support/android.dart';

/// WORKS-172 (2/5): the real activity rotates portrait -> landscape ->
/// portrait during the camera and after the reading, crossing the 800dp
/// breakpoint of `WsScaffold` (the AVD is ~914dp wide in landscape).
/// `DeviceStepSection` keeps its state: the typed draft and the reading.
void main() {
  appTest('rotation keeps the draft and the reading of the label', (app) async {
    final errors = <String>[];
    final restore = app.collectErrors(errors);
    State<DeviceStepSection> section() =>
        app.$.tester.state(find.byType(DeviceStepSection));
    try {
      app.useFixture('PARTIAL');
      await app.openNewDeviceForm('Lia Etiqueta', Scenario.lsReadCustomer);
      await app.type('newOrder.newDeviceSerial', 'RASCUNHO-ROT-1');
      final before = section();
      expect(app.logicalSize.width, lessThan(800));

      // Rotates with the real camera open and shoots in landscape.
      await app.openNativeCamera();
      await app.rotate(landscape: true);
      expect(app.logicalSize.width, greaterThanOrEqualTo(800));
      await app.see(app.id('labelCamera.shutter'));
      await app.shootLabel();

      // The reading filled the form; the typed serial stayed.
      await app.seeValue('newOrder.newDeviceBrand', 'Brastemp');
      await app.seeValue('newOrder.newDeviceSerial', 'RASCUNHO-ROT-1');

      // Landscape (wide layout) and back to portrait keep the same state.
      await app.rotate(landscape: true);
      expect(app.logicalSize.width, greaterThanOrEqualTo(800));
      await app.seeValue('newOrder.newDeviceBrand', 'Brastemp');
      await app.seeValue('newOrder.newDeviceSerial', 'RASCUNHO-ROT-1');
      expect(identical(section(), before), isTrue, reason: 'section remounted');

      await app.rotate(landscape: false);
      expect(app.logicalSize.width, lessThan(800));
      await app.seeValue('newOrder.newDeviceBrand', 'Brastemp');
      await app.seeValue('newOrder.newDeviceSerial', 'RASCUNHO-ROT-1');
      expect(identical(section(), before), isTrue, reason: 'section remounted');
      expect(errors.where((e) => e.contains('overflowed')), isEmpty);
    } finally {
      restore();
      app.useFixture(null);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
      // The configuration change re-sends the accessibility state: let the
      // engine settle before the end-of-test semantics check.
      await app.$.pump(const Duration(seconds: 2));
    }
  });
}
