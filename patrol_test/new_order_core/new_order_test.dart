import 'package:flutter_test/flutter_test.dart';

import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_new_order_atomic.yaml`.
void main() {
  appTest('creates the device and the order in one step', (app) async {
    await app.searchNewOrder('Gabi Lote A');
    await app.tap(app.customerCard('11988880005'));

    await app.tapId('newOrder.openNewDeviceForm');
    await app.pick('newOrder.newDeviceType', 'Notebook');
    await app.pick('newOrder.newDeviceBrand', 'Lenovo');
    await app.pick(
      'newOrder.newDeviceModel',
      'IdeaPad 3',
      option: 'Criar novo modelo: "IdeaPad 3"',
    );
    // The API creates the model and normalizes the name. On the web, a color
    // typed before the answer arrives loses its suggestions.
    await app.seeValue('newOrder.newDeviceModel', 'Ideapad 3');
    await app.pick('newOrder.newDeviceColors', 'Preto');
    await app.tapId('newOrder.addDeviceLabel');
    await app.type('newOrder.newDeviceLabel', 'Etiqueta Gabi 01');
    await app.tapId('newOrder.confirmNewDevice');

    await app.see(app.id('newOrder.problemInput'));
    // No delivered order yet: nothing to revise.
    expect(app.id('newOrder.revisionSwitch'), findsNothing);
    await app.type('newOrder.problemInput', 'Teclado falhando');
    await app.tapId('newOrder.submitOrderButton');
    await app.tapId('newOrder.dialogOpenOrder');

    await app.see(app.id('orderDetails.status'));
    await app.seeText('Garantia: 90 dias após entrega');
    await app.seeText(RegExp('lenovo.*ideapad 3', caseSensitive: false));
    await app.seeText(RegExp('Teclado falhando'));
    expect(app.id('orderDetails.revision'), findsNothing);

    // Saved in the API, not only in memory.
    await app.launch();
    await app.openCustomer('Gabi Lote A', Scenario.gabiCustomer);
    await app.seeText(RegExp('Etiqueta Gabi 01'));
    await app.seeText(RegExp('Teclado falhando'));
  });
}
