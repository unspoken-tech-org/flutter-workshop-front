import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/label_scan.dart';
import '../support/scenario.dart';

/// A1 (WORKS-167): voltage typed by hand in the new device form, shown and
/// edited (and cleared) in the order details; never in the customer devices
/// nor in "Outros Aparelhos". Vera's other phone has 220V in the database.
void main() {
  appTest('voltage is saved, edited and cleared in the order', (app) async {
    final api = await LabelScanApi.signIn();
    const other = 'AP-${Scenario.lsVoltageOtherDevice}';
    await app.openNewDeviceForm('Vera Etiqueta', Scenario.lsVoltageCustomer);
    await app.pick('newOrder.newDeviceType', 'Celular');
    await app.pick('newOrder.newDeviceBrand', 'Samsung');
    await app.pick('newOrder.newDeviceModel', 'Galaxy S23');
    await app.pick('newOrder.newDeviceColors', 'Preto');
    await app.see(
      app.dropdownShows('newOrder.newDeviceVoltage', 'Não informado'),
    );
    await app.tapId('newOrder.newDeviceVoltage');
    await app.tapId('newOrder.newDeviceVoltage.bivolt');
    await app.see(app.dropdownShows('newOrder.newDeviceVoltage', 'Bivolt'));
    // Same model as the other phone: a label tells them apart.
    await app.type('newOrder.newDeviceLabel', 'Capa azul');
    await app.tapId('newOrder.confirmNewDevice');
    await app.submitOrder('Tela piscando');

    await app.seeShown(RegExp(r'\bBivolt\b'));
    final order = await api.onlyOrder(Scenario.lsVoltageCustomer);
    final orderId = '${order['id']}';
    expect((order['customerDevice'] as Map)['voltage'], 'BIVOLT');

    // Other devices of the customer: no voltage, although the phone has one.
    await app.tapId('orderDetails.tab.otherDevices');
    await app.seeShown(RegExp(other));
    app.absent(app.shown(RegExp(r'\b220V\b')));

    await app.tapId('orderDetails.editPhysicalDevice');
    await app.see(
      app.dropdownShows('orderDetails.physicalDevice.voltage', 'Bivolt'),
    );
    await app.tapId('orderDetails.physicalDevice.voltage');
    await app.tapId('orderDetails.physicalDevice.voltage.v220');
    await app.tapId('orderDetails.physicalDevice.save');
    await app.gone(app.id('orderDetails.physicalDevice.save'));
    await app.seeShown(RegExp(r'\b220V\b'));
    expect(
      ((await api.order(orderId))['customerDevice'] as Map)['voltage'],
      'V220',
    );

    await app.tapId('orderDetails.editPhysicalDevice');
    await app.tapId('orderDetails.physicalDevice.voltage');
    await app.tapId('orderDetails.physicalDevice.voltage.notInformed');
    await app.tapId('orderDetails.physicalDevice.save');
    await app.gone(app.id('orderDetails.physicalDevice.save'));
    await app.settle();
    app.absent(app.shown(RegExp(r'\b220V\b')));
    expect(
      ((await api.order(orderId))['customerDevice'] as Map)['voltage'],
      isNull,
    );

    // Customer details: the device cards never show the voltage.
    await app.openCustomerById(Scenario.lsVoltageCustomer);
    await app.see(app.id('customerDetail.device.$other.addSimilar'));
    await app.settle();
    app.absent(app.shown(RegExp(r'\b220V\b')));
    app.absent(app.shown(RegExp(r'\bBivolt\b')));
  });
}
