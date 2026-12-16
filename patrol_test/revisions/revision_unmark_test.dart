import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_revision_unmark_keeps_origin.yaml`.
void main() {
  appTest('unmarking a revision asks first and makes the order billable', (
    app,
  ) async {
    const noCharge = 'Revisão é sem cobrança. Desmarque a revisão para cobrar.';
    await app.openOrder(Scenario.juliaOrder);
    await app.tapId('orderDetails.revision');
    await app.seeShown(
      RegExp(r'Taxa e valor ficam em R\$.0,00; informe-os ao editar a OS'),
    );
    await app.tapId('orderDetails.reclassifyRevision.cancel');
    await app.seeShown(noCharge);
    await app.tapId('orderDetails.revision');
    await app.tapId('orderDetails.reclassifyRevision.confirm');
    await app.gone(app.shown(noCharge));

    // Persisted: what shows up after a restart came from the API.
    await app.launch();
    await app.openOrder(Scenario.juliaOrder);
    await app.see(app.id('orderDetails.revision'));
    await app.seeShown(AppTester.whole(r'R\$.0,00'));
    app.absent(app.shown(noCharge));
  });
}
