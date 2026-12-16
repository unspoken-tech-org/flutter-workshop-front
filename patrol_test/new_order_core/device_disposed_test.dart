import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_device_disposed.yaml`.
void main() {
  appTest('a disposed device shows its badge and cannot be picked', (
    app,
  ) async {
    await app.searchNewOrder('Fabio Lote A');
    await app.tap(app.customerCard('11988880004'));
    await app.see(app.id('newOrder.deviceCard.AP-${Scenario.fabioDevice}'));
    await app.seeShown(RegExp('Descartado'));
    app.absent(app.id('newOrder.selectDevice.AP-${Scenario.fabioDevice}'));
    app.absent(app.id('newOrder.problemInput'));
  });
}
