import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_new_order_search_by_ap.yaml`.
void main() {
  appTest('an AP- code finds the owner and the device', (app) async {
    await app.searchNewOrder('AP-${Scenario.carlaDevice}');
    await app.see(app.customerCard('11988880001'));
    await app.gone(app.customerCard('11988880002'));
    await app.tap(app.customerCard('11988880001'));
    await app.see(app.id('newOrder.deviceCard.AP-${Scenario.carlaDevice}'));
    await app.see(app.id('newOrder.selectDevice.AP-${Scenario.carlaDevice}'));
  });
}
