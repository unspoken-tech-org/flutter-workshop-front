import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `e2e-maestro/flows/f24_new_order_from_delivered.yaml`.
void main() {
  appTest('a delivered order opens a new one, as a revision in warranty', (
    app,
  ) async {
    const suggest = 'Abrir nova OS (sugerir revisão)';
    await app.openOrder(Scenario.anaOrder);
    await app.seeShown(suggest);
    await app.seeMatch('.*Garantia ativa até.*');
    await app.tapId('orderDetails.openNewOrder');
    await app.see(app.id('newOrder.selectDevice.AP-${Scenario.anaDevice}'));
    await app.seeShown('Passo 2 — Aparelho de Ana Lote D');
    await app.seeShown('Continuar com aparelho');
    await app.tapId('newOrder.selectDevice.AP-${Scenario.anaDevice}');
    await app.see(app.id('newOrder.problemInput'));
    await app.seeShown('Nova Ordem de Serviço');
    await app.see(app.id('newOrder.revisionSwitch'));
    await app.see(app.id('newOrder.inspectionFeeBlockedInput'));

    // Out of warranty: a new order, with the fee.
    await app.go('/home');
    await app.see(app.id('home.newOrder'));
    await app.openOrder(Scenario.brunoOrder);
    await app.seeShown('Abrir nova OS para este aparelho');
    app.absent(app.shown(suggest));
    await app.tapId('orderDetails.openNewOrder');
    await app.tapId('newOrder.selectDevice.AP-${Scenario.brunoDevice}');
    await app.see(app.id('newOrder.problemInput'));
    await app.see(app.id('newOrder.revisionSwitch'));
    await app.see(app.id('newOrder.inspectionFeeInput'));
  });
}
