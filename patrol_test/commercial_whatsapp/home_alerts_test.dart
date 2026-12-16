import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f26_home_alertas_operacionais.yaml`.
///
/// Each operational alert of the Home opens the orders it counts.
void main() {
  appTest('the Home alerts open the orders they count', (app) async {
    await app.seeText('Alertas operacionais');
    await app.see(app.id('home.alert.readyAwaitingPickup'));
    await app.seeShown(RegExp('Prontos para retirada'));
    await app.seeShown(RegExp('Sem retirada há mais de 7 dias'));
    await app.see(app.id('home.alert.withoutContact'));
    await app.seeShown(RegExp('Sem retorno ao cliente'));
    await app.seeShown(RegExp(r'1 aguardando · 0 não aprovados \(\+5d\)'));

    await app.tapId('home.alert.readyAwaitingPickup');
    await app.see(app.id('ordersList.alertFilterChip'));
    await app.seeShown(RegExp('OS encontradas: 3'));
    for (final order in [
      Scenario.liaReadyOrder1,
      Scenario.liaReadyOrder2,
      Scenario.liaReadyOrder3,
    ]) {
      await app.see(app.id('ordersList.card.$order'));
    }
    await app.gone(app.id('ordersList.card.${Scenario.liaWaitingOrder}'));

    await app.tapId('drawer.home');
    await app.tapId('home.alert.withoutContact');
    await app.see(app.id('ordersList.alertFilterChip'));
    await app.seeShown(RegExp('OS encontradas: 1'));
    await app.see(app.id('ordersList.card.${Scenario.liaWaitingOrder}'));
    await app.gone(app.id('ordersList.card.${Scenario.liaReadyOrder1}'));
  });
}
