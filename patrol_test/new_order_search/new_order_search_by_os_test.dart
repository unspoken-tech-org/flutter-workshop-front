import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_new_order_search_by_os.yaml`.
void main() {
  appTest('an OS- code, in any case, finds the customer', (app) async {
    await app.searchNewOrder('os-${Scenario.elisaOrder}');
    await app.see(app.customerCard('11988880003'));
    await app.gone(app.customerCard('11988880002'));
    await app.tap(app.customerCard('11988880003'));
    await app.see(app.id('newOrder.openNewDeviceForm'));
  });
}
