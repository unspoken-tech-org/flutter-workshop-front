import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_new_order_revision_in_warranty.yaml`.
void main() {
  appTest('a revision in warranty has no fee and keeps the origin', (
    app,
  ) async {
    const device = 'AP-${Scenario.carlaDevice}';
    await app.searchNewOrder('Carla Lote A');
    await app.tap(app.customerCard('11988880001'));
    await app.see(app.id('newOrder.selectDevice.$device'));
    await app.see(app.id('newOrder.device.$device.lastOrder'));
    await app.tapId('newOrder.selectDevice.$device');
    await app.see(app.id('newOrder.revisionSwitch'));
    await app.see(app.id('newOrder.inspectionFeeBlockedInput'));
    await app.tapId('newOrder.revisionSwitch');
    await app.see(app.id('newOrder.inspectionFeeInput'));
    await app.type('newOrder.inspectionFeeInput', '5000');
    await app.tapId('newOrder.revisionSwitch');
    await app.see(app.id('newOrder.inspectionFeeBlockedInput'));
    await app.type('newOrder.problemInput', 'Tela trincada');
    await app.tapId('newOrder.submitOrderButton');
    await app.see(app.id('newOrder.dialogOpenOrder'));
    // The summary row shows the label and the value apart; Maestro reads them
    // merged as "Revisão Sim (origem OS-NNNN)".
    await app.seeText('Revisão');
    await app.seeText(RegExp('^Sim \\(origem OS-0*${Scenario.carlaOrder}\\)'));
    await app.tapId('newOrder.dialogOpenOrder');

    await app.see(app.id('orderDetails.status'));
    await app.see(app.id('orderDetails.revision'));
    await app.seeShown(RegExp('Origem: OS-0*${Scenario.carlaOrder}'));
    await app.seeShown(RegExp('Tela trincada'));
    await app.seeShown(RegExp(r'R\$.0,00'));

    // Persisted: what shows up after a restart came from the API.
    await app.launch();
    await app.openCustomer('Carla Lote A', Scenario.carlaCustomer);
    await app.seeShown(RegExp('Tela trincada'));
  });
}
