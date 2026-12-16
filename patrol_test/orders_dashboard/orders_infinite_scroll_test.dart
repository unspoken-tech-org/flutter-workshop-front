import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_orders_infinite_scroll.yaml`.
void main() {
  appTest('loads the orders 12 at a time up to the end of the list', (
    app,
  ) async {
    const total = Scenario.pagedTotal;
    await app.openOrders();
    await app.type('ordersList.search', Scenario.vanessaQuery);
    await app.seeText('OS encontradas: $total');
    // The 12 orders of the first page do not fill the 3-column grid: the app
    // already asks for the second page; the 25th (third page) is not loaded.
    app.absent(app.id('ordersList.card.${Scenario.vanessaOrder25}'));
    app.absent(app.id('ordersList.endOfList'));
    await app.scrollTo(
      app.id('ordersList.endOfList'),
      inside: app.id(RegExp(r'^ordersList\.card\.')),
    );
    await app.seeLabel('Fim da lista · $total OS');
    await app.see(app.id('ordersList.card.${Scenario.vanessaOrder25}'));
    await app.see(app.id('ordersList.card.${Scenario.vanessaOrder30}'));

    // The filters bar scrolls with the list (DS v2): go back to the top.
    await app.scrollTo(
      app.id('ordersList.advancedButton'),
      inside: app.id(RegExp(r'^ordersList\.card\.')),
      deltaY: 400,
    );
    await app.openFilters();
    await app.tapId('ordersList.panel.statusChip.ENTREGUE');
    await app.closeFilters('1');
    await app.see(app.id('ordersList.card.${Scenario.vanessaDelivered}'));
    await app.seeLabel('Fim da lista · 1 OS');
    await app.tapId('ordersList.strip.clearAll');
    await app.seeText('OS encontradas: $total');
  });
}
