import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/label_scan.dart';
import '../support/scenario.dart';

/// A1 (WORKS-167): devices of the same model without a serial. The one with
/// an open order cannot be picked; the free one gets the serial in a PATCH
/// that keeps its voltage.
void main() {
  appTest('a model match fills the serial of the chosen device', (app) async {
    final api = await LabelScanApi.signIn();
    await app.openNewDeviceForm('Mauro Etiqueta', Scenario.lsMwsCustomer);
    await app.scanLabel();

    const free = 'labelScan.candidate.${Scenario.lsMwsFreeDevice}';
    const busy = 'labelScan.candidate.${Scenario.lsMwsBusyDevice}';
    await app.see(app.id(free));
    await app.see(app.id(busy));
    expect(
      app.$.tester.widget<Semantics>(app.id(busy)).properties.enabled,
      isFalse,
    );
    expect(
      app.$.tester.widget<Semantics>(app.id(free)).properties.enabled,
      isTrue,
    );
    await app.seeShown(RegExp('Na oficina'));

    await app.tapId(free);
    await app.gone(app.id(free));
    await app.submitOrder('Vazamento na base');

    final device = await api.device(Scenario.lsMwsFreeDevice);
    expect(device['serialNumber'], 'SN-TESTE-0001');
    final orders = (device['orders'] as List).cast<Map<String, dynamic>>();
    expect(orders, hasLength(1));
    final order = await api.order('${orders.single['id']}');
    // The label says V127, but the device already had 220V: kept.
    expect((order['customerDevice'] as Map)['voltage'], 'V220');
    final busyDevice = await api.device(Scenario.lsMwsBusyDevice);
    expect(busyDevice['serialNumber'], isNull);
  });
}
