import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/label_scan.dart';
import '../support/scenario.dart';

/// A1 (WORKS-167): no device of the customer matches; type, brand and model
/// exist in the catalog and come selected, with the serial and the voltage.
void main() {
  appTest('a catalog match fills the new device form', (app) async {
    final api = await LabelScanApi.signIn();
    await app.openNewDeviceForm('Nina Etiqueta', Scenario.lsNoneCustomer);
    await app.scanLabel();

    await app.seeValue('newOrder.newDeviceType', 'Purificador De Água');
    await app.seeValue('newOrder.newDeviceBrand', 'Brastemp');
    await app.seeValue('newOrder.newDeviceModel', 'Brm54');
    await app.seeValue('newOrder.newDeviceSerial', 'SN-TESTE-0001');
    await app.see(app.dropdownShows('newOrder.newDeviceVoltage', '127V'));
    // Selected items: the clear button, not a query to pick from.
    await app.see(app.id('newOrder.newDeviceModel.clear'));
    // Read with high confidence: nothing to review.
    app.absent(app.id(RegExp(r'^labelScan\.lowConfidence\.')));
    // Sara owns the serial: only a warning, nothing about her.
    await app.see(app.id('labelScan.serialOnOtherCustomerWarning'));

    await app.pick('newOrder.newDeviceColors', 'Branco');
    await app.tapId('newOrder.confirmNewDevice');
    await app.submitOrder('Nao gela');
    await app.seeShown(RegExp(r'\b127V\b'));

    final order = await api.onlyOrder(Scenario.lsNoneCustomer);
    final device = order['customerDevice'] as Map<String, dynamic>;
    expect(device['serialNumber'], 'SN-TESTE-0001');
    expect(device['voltage'], 'V127');
    expect(device['brand'], 'brastemp');
  });
}
