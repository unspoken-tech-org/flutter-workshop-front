import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/label_scan.dart';
import '../support/scenario.dart';

/// A1 (WORKS-167), fixture LOW_CONFIDENCE: Electrolux / LEB20 /
/// "Purificador de Água", none of them in the catalog. Brand and model become
/// queries, the type stays empty with the label hint, low-confidence fields
/// are highlighted, focus searches, and items are created only by "Criar novo".
void main() {
  appTest('a label without catalog match creates through "Criar novo"', (
    app,
  ) async {
    final api = await LabelScanApi.signIn();
    await app.openNewDeviceForm('Lia Etiqueta', Scenario.lsReadCustomer);
    await app.scanLabel();

    await app.seeValue('newOrder.newDeviceBrand', 'Electrolux');
    await app.seeValue('newOrder.newDeviceModel', 'LEB20');
    await app.seeValue('newOrder.newDeviceType', '');
    await app.seeShown(
      RegExp('Lido na etiqueta: "Purificador de Água" — não está no catálogo'),
    );
    await app.see(app.dropdownShows('newOrder.newDeviceVoltage', '127V'));
    for (final key in ['type', 'brand', 'model', 'voltage']) {
      await app.see(app.id('labelScan.lowConfidence.$key'));
    }
    // Filled by the scan: no search until the field is touched.
    await app.settle();
    app.absent(app.id('newOrder.newDeviceBrand.create'));

    await app.seeValue('newOrder.newDeviceModel', 'LEB20');

    await app.touchField('newOrder.newDeviceBrand');
    await app.tapId('newOrder.newDeviceBrand.create');
    await app.see(app.id('newOrder.newDeviceBrand.clear'));

    // A new brand clears the model, which is typed again.
    await app.type('newOrder.newDeviceModel', 'LEB20');
    await app.seeShown(RegExp(r'"LEB20"', caseSensitive: false));
    await app.tapId('newOrder.newDeviceModel.create');
    await app.see(app.id('newOrder.newDeviceModel.clear'));

    // Empty type: touching it does not search.
    await app.touchField('newOrder.newDeviceType');
    await app.settle();
    app.absent(app.id('newOrder.newDeviceType.create'));
    await app.type('newOrder.newDeviceType', 'Purificador de Água');
    await app.seeShown(RegExp(r'"Purificador de Água"', caseSensitive: false));
    await app.tapId('newOrder.newDeviceType.create');
    await app.see(app.id('newOrder.newDeviceType.clear'));

    await app.pick('newOrder.newDeviceColors', 'Branco');
    await app.tapId('newOrder.confirmNewDevice');
    await app.submitOrder('Nao liga');

    final device =
        (await api.onlyOrder(Scenario.lsReadCustomer))['customerDevice']
            as Map<String, dynamic>;
    expect(device['type'], 'purificador de água');
    expect(device['brand'], 'electrolux');
    expect(device['model'], 'leb20');
    expect(device['voltage'], 'V127');
  });
}
