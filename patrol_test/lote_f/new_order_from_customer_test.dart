import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `e2e-maestro/flows/f24_new_order_from_customer_detail.yaml`.
void main() {
  appTest('a new order from the customer starts at the device step', (
    app,
  ) async {
    await app.openCustomer('Rita Lote F', Scenario.ritaCustomer);
    await app.tapId('customerDetail.newOrderButton');
    await app.see(app.id('newOrder.deviceStep'));
    await app.seeText('Passo 2 — Aparelho de Rita Lote F');
    await app.see(app.id('newOrder.selectedCustomer'));
    await app.gone(app.id('newOrder.customerSearch'));
    for (final device in [
      Scenario.ritaDeviceA,
      Scenario.ritaDeviceB,
      Scenario.ritaClosedDevice,
    ]) {
      await app.see(app.id('newOrder.deviceCard.AP-$device'));
    }

    await app.tapId('newOrder.backToStep1');
    await app.see(app.id('newOrder.customerSearch'));
    await app.seeText('Passo 1 — Selecionar ou Cadastrar Cliente');
    await app.gone(app.id('newOrder.deviceStep'));
  });
}
