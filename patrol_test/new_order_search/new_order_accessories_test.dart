import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_new_order_accessories.yaml`.
void main() {
  appTest('creates an accessory in a new order and offers it again', (
    app,
  ) async {
    const accessory = 'Capa E2E Azul';
    await app.searchNewOrder('Gabi Lote A');
    await app.tap(app.customerCard('11988880005'));
    await app.tapId('newOrder.openNewDeviceForm');
    await app.pick('newOrder.newDeviceType', 'Tablet');
    await app.pick('newOrder.newDeviceBrand', 'Samsung');
    await app.pick(
      'newOrder.newDeviceModel',
      'Galaxy Tab A9',
      option: 'Criar novo modelo: "Galaxy Tab A9"',
    );
    await app.gone(app.text('Criar novo modelo: "Galaxy Tab A9"'));
    await app.pick('newOrder.newDeviceColors', 'Preto');
    await app.tapId('newOrder.addDeviceLabel');
    await app.type('newOrder.newDeviceLabel', 'Etiqueta Gabi 02');
    await app.tapId('newOrder.confirmNewDevice');
    await app.see(app.id('newOrder.accessoryCombobox'));
    await app.type('newOrder.problemInput', 'Bateria estufada');
    await app.pick(
      'newOrder.accessoryCombobox',
      accessory,
      option: 'Criar novo acessório: "$accessory"',
    );
    await app.see(app.id('newOrder.selectedAccessory.$accessory'));
    await app.tapId('newOrder.submitOrderButton');
    await app.tapId('newOrder.dialogOpenOrder');
    await app.see(app.id('orderDetails.status'));
    await app.seeShown(RegExp('Bateria estufada'));

    // The new accessory is offered in the next order.
    await app.go('/home');
    await app.searchNewOrder('Elisa Lote A');
    await app.tap(app.customerCard('11988880003'));
    await app.tapId('newOrder.cloneDevice.AP-${Scenario.elisaDevice}');
    await app.type('newOrder.newDeviceLabel', 'Etiqueta Acessorio R14');
    await app.tapId('newOrder.confirmNewDevice');
    await app.type('newOrder.accessoryCombobox', 'Capa E2E');
    await app.seeText(accessory);
  });
}
