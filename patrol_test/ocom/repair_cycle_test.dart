import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `e2e-maestro/flows/f26_referencia_prazo_ciclo_medio.yaml`.
///
/// The average repair cycle of the last 90 days, rounded to whole days and
/// without the number of orders: general 4,7 days, Celular 3,0.
void main() {
  appTest('shows the average repair cycle without counting orders', (
    app,
  ) async {
    await app.openCustomer('Lia Comercial', Scenario.liaCustomer);
    await app.tapId('customerDetail.newOrderButton');
    await app.see(app.id('newOrder.deviceStep'));
    await app.tapId('newOrder.selectDevice.AP-${Scenario.liaDevice}');
    await app.see(app.id('newOrder.problemInput'));
    await app.seeText('Passo 3 — Dados da Ordem de Serviço');
    await app.seeText('Referência de prazo · Últimos 90 dias');
    await app.see(app.id('newOrder.repairCycle.general'));
    await app.seeShown(RegExp('Geral · 5 dias'));
    await app.see(app.id('newOrder.repairCycle.deviceType'));
    await app.seeShown(RegExp('Celular · 3 dias'));
    app.absent(app.shown(RegExp('Geral · .*OS')));
    app.absent(app.shown(RegExp('Celular · [0-9]+ OS')));

    await app.openOrder(Scenario.liaReadyOrder1);
    await app.see(app.id('orderDetails.repairCycle.deviceType'));
    await app.seeShown(RegExp('Ciclo médio para Celular: 3 dias'));
    app.absent(app.shown(RegExp('Ciclo médio para Celular: .*OS')));
  });
}
