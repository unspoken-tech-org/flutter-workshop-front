import '../support/app_tester.dart';

/// Port of `workshop-e2e-stack/flows/smoke_customers.yaml`.
void main() {
  appTest('finds a customer by name and opens the record', (app) async {
    await app.openCustomers();
    await app.see(app.id('customersList.card.2'));

    await app.type('customersList.searchField', 'Ana Beatriz');
    await app.gone(app.id('customersList.card.2'));
    await app.tapId('customersList.card.1');

    await app.seeText('Ficha do Cliente');
    await app.seeText('Ana Beatriz Silva');
    await app.seeText('ana.beatriz@example.com');
    await app.seeText('Aparelhos do Cliente');
  });
}
