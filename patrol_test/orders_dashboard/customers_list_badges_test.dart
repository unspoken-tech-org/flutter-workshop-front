import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_customers_list_badges.yaml`.
///
/// The card is one semantics node with the name, the contacts and the badges.
void main() {
  appTest('the customer card shows the activity badges', (app) async {
    await app.openCustomers();
    await app.type('customersList.searchField', 'Rita Lote F');
    final rita = app.id('customersList.card.${Scenario.ritaCustomer}');
    await app.see(rita);
    await app.seeLabel(RegExp('3 aparelhos'));
    await app.seeLabel(RegExp('2 OS abertas'));
    await app.seeLabel(RegExp('Última visita: ${Scenario.ritaLastVisit}'));

    await app.type('customersList.searchField', 'Ursula Lote F');
    await app.see(app.id('customersList.card.${Scenario.ursulaCustomer}'));
    await app.gone(rita);
    await app.seeLabel(RegExp('Sem aparelhos'));
    app.absent(app.label(RegExp('OS abertas')));
    app.absent(app.label(RegExp('Última visita')));
  });
}
