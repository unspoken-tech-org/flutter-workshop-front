import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_revision_mark_later_expired.yaml`.
void main() {
  appTest('marking a revision with an expired origin asks first', (app) async {
    const noCharge = 'Revisão é sem cobrança. Desmarque a revisão para cobrar.';
    await app.openOrder(Scenario.kaioOrder);
    await app.tapId('orderDetails.revision');
    await app.seeShown(RegExp('A garantia venceu em'));
    await app.tapId('orderDetails.reclassifyRevision.cancel');
    await app.gone(app.shown(RegExp('A garantia venceu em')));
    app.absent(app.shown(noCharge));
    await app.tapId('orderDetails.revision');
    await app.tapId('orderDetails.reclassifyRevision.confirm');
    await app.seeShown(noCharge);
  });
}
