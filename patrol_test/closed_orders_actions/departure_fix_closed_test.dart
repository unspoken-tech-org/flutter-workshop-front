import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_departure_fix_closed.yaml`.
///
/// The departure date of a closed order can be fixed, never to the future,
/// and the warranty follows it.
void main() {
  appTest('fixes the departure date of a closed order', (app) async {
    const warranty =
        '.*Garantia ativa até ${Scenario.pickValidWarrantyUntil}.*';
    await app.openOrder(Scenario.diegoOrder);
    await app.seeShown(Scenario.diegoDepartureDate);
    await app.tapId('orderDetails.departureDate');
    await app.see(app.shown('Salvar data'));
    await app.typeDate(Scenario.pickFutureInput);
    await app.tap(app.shown('Salvar data'));
    await app.seeShown('Fora de alcance.');
    await app.tap(app.shown('Cancelar'));
    await app.gone(app.shown('Fora de alcance.'));
    await app.seeShown(Scenario.diegoDepartureDate);

    await app.tapId('orderDetails.departureDate');
    await app.see(app.shown('Salvar data'));
    await app.pickDay(Scenario.pickValidLabel);
    await app.tap(app.shown('Salvar data'));
    await app.seeMatch(warranty);

    // Persisted: what shows up after a restart came from the API.
    await app.launch();
    await app.openOrder(Scenario.diegoOrder);
    await app.seeShown(Scenario.pickValidDate);
    await app.seeMatch(warranty);
  });
}
