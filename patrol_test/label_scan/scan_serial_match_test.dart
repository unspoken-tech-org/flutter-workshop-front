import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/label_scan.dart';
import '../support/scenario.dart';

/// A1 (WORKS-167): the label serial matches a device of the customer.
void main() {
  appTest('a serial match opens the order for the existing device', (
    app,
  ) async {
    final api = await LabelScanApi.signIn();
    await app.openNewDeviceForm('Sara Etiqueta', Scenario.lsSerialCustomer);
    await app.scanLabel();

    await app.see(app.id('labelScan.useExistingDevice'));
    await app.seeShown(
      RegExp('Etiqueta corresponde ao aparelho AP-${Scenario.lsSerialDevice}'),
    );
    await app.tapId('labelScan.useExistingDevice');
    await app.gone(app.id('labelScan.useExistingDevice'));

    // The existing device goes to step 2; the order carries the labelScanId.
    await app.submitOrder('Nao sai agua');
    final order = await api.onlyOrder(Scenario.lsSerialCustomer);
    final device = order['customerDevice'] as Map<String, dynamic>;
    expect('${device['id']}', Scenario.lsSerialDevice);
    expect(device['serialNumber'], 'SN-TESTE-0001');
    // No new device: the scan did not create a duplicate.
    expect(await api.deviceIds(Scenario.lsSerialCustomer), [
      int.parse(Scenario.lsSerialDevice),
    ]);
  });
}
