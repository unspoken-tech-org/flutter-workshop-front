import '../support/app_tester.dart';

/// Port of `workshop-e2e-stack/flows/f24_new_order_search_not_found.yaml`.
void main() {
  appTest('an unknown code finds nothing, without an error', (app) async {
    final cards = app.id(RegExp(r'^newOrder\.customerCard\.'));
    final error = app.shown(RegExp('Não foi possível'));
    await app.openNewOrder();
    for (final query in ['AP-999999', 'OS-999999']) {
      await app.type('newOrder.customerSearch', query);
      await app.settle();
      app.absent(cards);
      app.absent(error);
    }
    await app.see(app.id('newOrder.step1'));
  });
}
