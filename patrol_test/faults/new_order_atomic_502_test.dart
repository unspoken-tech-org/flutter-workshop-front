import '../support/app_tester.dart';
import '../support/proxy_mode.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/faults/f24_new_order_atomic_502.yaml`.
///
/// A 502 on the atomic creation shows the error, keeps the form filled and
/// leaves no device/order persisted for the customer.
void main() {
  appTest(
    'a 502 on atomic creation keeps the form and persists nothing',
    (app) async {
      await app.searchNewOrder('Gabi Lote A');
      await app.tap(app.customerCard('11988880005'));
      await app.tapId('newOrder.openNewDeviceForm');

      await app.pick('newOrder.newDeviceType', 'Notebook');
      await app.pick('newOrder.newDeviceBrand', 'Lenovo');
      await app.pick(
        'newOrder.newDeviceModel',
        'IdeaPad 502',
        option: 'Criar novo modelo: "IdeaPad 502"',
      );
      await app.seeValue('newOrder.newDeviceModel', 'Ideapad 502');
      await app.pick('newOrder.newDeviceColors', 'Preto');
      await app.tapId('newOrder.addDeviceLabel');
      await app.type('newOrder.newDeviceLabel', 'Etiqueta Gabi 502');
      await app.tapId('newOrder.confirmNewDevice');

      await app.see(app.id('newOrder.problemInput'));
      await app.type('newOrder.problemInput', 'Falha 502 controlada');
      await app.tapId('newOrder.submitOrderButton');

      // The proxy returns 502: the global error is shown and the form stays.
      await app.seeMatch('.*Erro interno.*');
      app.absent(app.id('newOrder.dialogOpenOrder'));
      await app.see(app.id('newOrder.submitOrderButton'));
      await app.see(app.id('newOrder.problemInput'));
      await app.seeMatch('.*\\(Etiqueta Gabi 502\\).*');

      // Reloading the customer record proves nothing was persisted.
      await app.launch();
      await app.openCustomer('Gabi Lote A', Scenario.gabiCustomer);
      await app.seeShown('Nenhum aparelho cadastrado para este cliente.');
    },
    beforeLaunch: () => setProxyMode('502:POST:/v1/service-orders'),
    afterTest: resetProxyMode,
  );
}
