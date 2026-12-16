import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_revision_expired_confirm.yaml`.
void main() {
  appTest('a revision out of warranty asks first', (app) async {
    await app.searchNewOrder('Diego Lote A');
    await app.tap(app.customerCard('11988880002'));
    await app.tapId('newOrder.selectDevice.AP-${Scenario.diegoDevice}');
    await app.see(app.id('newOrder.revisionSwitch'));
    await app.see(app.id('newOrder.inspectionFeeInput'));

    await app.tapId('newOrder.revisionSwitch');
    await app.see(app.id('newOrder.revisionExpiredDialog.cancel'));
    await app.seeShown(RegExp('Marcar como revisão fora da garantia'));
    await app.tapId('newOrder.revisionExpiredDialog.cancel');
    await app.see(app.id('newOrder.inspectionFeeInput'));

    await app.tapId('newOrder.revisionSwitch');
    await app.tapId('newOrder.revisionExpiredDialog.confirm');
    await app.see(app.id('newOrder.inspectionFeeBlockedInput'));
    await app.type('newOrder.problemInput', 'Tela trincada de novo');
    await app.tapId('newOrder.submitOrderButton');
    await app.see(app.id('newOrder.dialogOpenOrder'));
    // The summary row shows the label and the value apart; Maestro reads them
    // merged as "Revisão Sim (origem OS-NNNN)".
    await app.seeText('Revisão');
    await app.seeText(RegExp('^Sim \\(origem OS-0*${Scenario.diegoOrder}\\)'));
    await app.tapId('newOrder.dialogOpenOrder');
    await app.see(app.id('orderDetails.status'));
    await app.seeShown(RegExp('Tela trincada de novo'));
  });
}
