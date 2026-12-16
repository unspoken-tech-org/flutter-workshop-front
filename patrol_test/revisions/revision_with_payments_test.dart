import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_revision_mark_with_payments_409.yaml`.
void main() {
  appTest('an order with payments cannot become a revision', (app) async {
    await app.openOrder(Scenario.helenaOrder);
    await app.seeShown(AppTester.whole(r'R\$.50,00'));
    await app.tapId('orderDetails.revision');
    await app.seeShown(
      'Remova ou estorne os pagamentos registrados antes de marcar como '
      'revisão.',
    );
    await app.see(app.id('orderDetails.revision'));
    app.absent(app.shown(RegExp('^Revisão é sem cobrança')));
  });
}
