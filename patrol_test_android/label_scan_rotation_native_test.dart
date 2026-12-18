import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/device_step_section.dart';

import 'support/android.dart';

/// WORKS-172 (2/5): the real activity rotates to landscape during the
/// camera, then portrait -> landscape after the reading, crossing the 800dp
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

      // The camera page hands the form back in portrait. With the form in
      // front: landscape, portrait and landscape again cross the 800dp
      // breakpoint both ways and keep the state.
      await app.rotate(landscape: true);
      expect(app.logicalSize.width, greaterThanOrEqualTo(800));
      await app.rotate(landscape: false);
      expect(app.logicalSize.width, lessThan(800));
      await app.rotate(landscape: true);
      expect(app.logicalSize.width, greaterThanOrEqualTo(800));
      expect(identical(section(), before), isTrue, reason: 'section remounted');
      await app.seeValue('newOrder.newDeviceBrand', 'Brastemp');
      await app.seeValue('newOrder.newDeviceSerial', 'RASCUNHO-ROT-1');
      expect(errors.where((e) => e.contains('overflowed')), isEmpty);
    } finally {
      restore();
      app.useFixture(null);
      // Waits for portrait; rotate() also pumps a frame after it, so the
      // re-sent accessibility state settles before the semantics check.
      await app.rotate(landscape: false);
    }
  });
}
