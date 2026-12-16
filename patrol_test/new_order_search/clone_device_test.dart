import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_clone_device.yaml`.
void main() {
  appTest('clones a device in the workshop into a new order', (app) async {
    await app.searchNewOrder('Elisa Lote A');
    await app.tap(app.customerCard('11988880003'));
    await app.tapId('newOrder.cloneDevice.AP-${Scenario.elisaDevice}');
    await app.type('newOrder.newDeviceLabel', 'Clone E2E');
    await app.tapId('newOrder.confirmNewDevice');
    await app.see(app.id('newOrder.problemInput'));
    app.absent(app.id('newOrder.revisionSwitch'));
    await app.type('newOrder.problemInput', 'Não liga');
    await app.tapId('newOrder.submitOrderButton');
    await app.tapId('newOrder.dialogOpenOrder');
    await app.see(app.id('orderDetails.status'));
    await app.seeMatch('(?i).*motorola.*moto g24.*');
    await app.seeShown(RegExp('Não liga'));
  });
}
