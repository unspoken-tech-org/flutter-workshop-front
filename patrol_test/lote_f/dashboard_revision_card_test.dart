import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `e2e-maestro/flows/f24_dashboard_revision_card.yaml`.
void main() {
  appTest('the revision card counts open orders and opens them', (app) async {
    const total = Scenario.openRevisions;
    await app.see(app.id('home.stat.revision'));
    // The web joins the title and the count in one line; Linux breaks it.
    await app.seeLabel(
      AppTester.whole(
        r'Em revisão\s*'
        '$total'
        r'\s*Apenas OS em aberto',
      ),
    );
    await app.tapId('home.stat.revision');
    await app.seeText('Ordens de serviço');
    await app.seeText('OS encontradas: $total');
    // Only revision, or revision and open status.
    await app.seeLabel(AppTester.whole(r'Filtros avançados \([12]\)'));
    await app.see(app.id('ordersList.card.${Scenario.ritaOrderA}'));
    await app.see(app.id('ordersList.card.${Scenario.ritaOrderB}'));
    app.absent(app.id('ordersList.card.${Scenario.ritaClosedOrder}'));
    await app.scrollTo(
      app.id('ordersList.endOfList'),
      inside: app.id('ordersList.card.${Scenario.ritaOrderA}'),
    );
    await app.seeLabel('Fim da lista · $total OS');
  });
}
