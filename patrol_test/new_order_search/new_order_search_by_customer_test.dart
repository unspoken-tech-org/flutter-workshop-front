import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_new_order_search_by_customer.yaml`.
void main() {
  appTest('finds customers by name, phone and CPF', (app) async {
    final diego = app.shown(RegExp('Diego Lote A'));
    final fabio = app.shown(RegExp('Fabio Lote A'));
    await app.searchNewOrder('Diego Lote');
    await app.see(diego);
    await app.gone(fabio);

    await app.type('newOrder.customerSearch', '11988880004');
    await app.see(fabio);
    await app.gone(diego);

    await app.type('newOrder.customerSearch', Scenario.fabioCpf);
    await app.see(fabio);
    await app.gone(diego);
    await app.gone(app.shown(RegExp('Gabi Lote A')));
  });
}
