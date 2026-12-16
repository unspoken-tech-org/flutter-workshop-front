import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_device_has_open_order.yaml`.
void main() {
  appTest('a device in the workshop links to its order and can be cloned', (
    app,
  ) async {
    const device = 'AP-${Scenario.elisaDevice}';
    await app.searchNewOrder('Elisa Lote A');
    await app.tap(app.customerCard('11988880003'));
    await app.see(app.id('newOrder.openExistingOrder.$device'));
    await app.seeShown(RegExp('Ver OS-0*${Scenario.elisaOrder}'));
    await app.see(app.id('newOrder.cloneDevice.$device'));
    app.absent(app.id('newOrder.selectDevice.$device'));
    app.absent(app.id('newOrder.problemInput'));
    await app.tapId('newOrder.openExistingOrder.$device');
    await app.see(app.id('orderDetails.status'));
  });
}
