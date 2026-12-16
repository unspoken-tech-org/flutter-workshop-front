import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_order_accessories_edit.yaml`.
void main() {
  appTest('creates accessories from the order details', (app) async {
    await app.openOrder(Scenario.eduOrder);
    await app.tapId('orderDetails.editAccessories');
    for (final name in ['Cabo', 'Fonte', 'Capa', 'Suporte']) {
      await app.type('orderDetails.accessoriesDialog.search', '$name E2E A16');
      await app.tapId('orderDetails.accessoriesDialog.search.create');
    }
    await app.seeShown('SELECIONADOS (4)');
    await app.tapId('orderDetails.accessoriesDialog.save');
    await app.see(app.id('orderDetails.accessories.toggleMore'));
    await app.seeShown('Cabo E2E A16');
    await app.tapId('orderDetails.accessories.toggleMore');
    await app.seeShown('Suporte E2E A16');

    // Persisted: what shows up after a restart came from the API.
    await app.launch();
    await app.openOrder(Scenario.eduOrder);
    await app.tapId('orderDetails.accessories.toggleMore');
    await app.seeShown('Cabo E2E A16');
    await app.seeShown('Suporte E2E A16');
  });
}
