import '../support/app_tester.dart';

/// Port of `workshop-e2e-stack/flows/edge_customer_legacy_empty.yaml`.
///
/// Customer 4 of the base seed: legacy gender 'MALE' and no devices.
void main() {
  appTest('opens a legacy customer without devices', (app) async {
    await app.openCustomers();
    await app.type('customersList.searchField', 'Pedro Henrique');
    await app.see(app.id('customersList.card.4'));
    await app.gone(app.id('customersList.card.1'));
    await app.tapId('customersList.card.4');
    await app.seeShown('Ficha do Cliente');
    await app.seeShown('Pedro Henrique Costa');
    await app.seeShown('pedro.costa@example.com');
    await app.seeShown('Nenhum aparelho cadastrado para este cliente.');
    await app.see(app.id('customerDetail.newOrderButton'));
  });
}
