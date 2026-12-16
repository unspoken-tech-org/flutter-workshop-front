import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_dates_open_order.yaml`.
///
/// The entry date of an open order cannot be in the future.
void main() {
  appTest('edits the entry date of an open order', (app) async {
    await app.openOrder(Scenario.eduOrder);
    app.absent(app.id('orderDetails.departureDate'));
    await app.tapId('orderDetails.edit');
    await app.tapId('orderDetails.entryDate');
    await app.typeDate(Scenario.pickFutureInput);
    await app.tap(app.shown('OK'));
    await app.seeShown('Fora de alcance.');
    await app.tap(app.shown('Cancelar'));
    await app.gone(app.shown('Fora de alcance.'));

    await app.tapId('orderDetails.entryDate');
    await app.see(app.shown('Mudar para modo de entrada'));
    await app.pickDay(Scenario.pickValidLabel);
    await app.tap(app.shown('OK'));
    await app.tapId('orderDetails.save');
    await app.see(app.id('orderDetails.edit'));

    // Persisted: what shows up after a restart came from the API.
    await app.launch();
    await app.openOrder(Scenario.eduOrder);
    await app.seeShown(Scenario.pickValidDate);
  });
}
