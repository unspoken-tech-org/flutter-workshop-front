import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_revision_no_payment.yaml`.
void main() {
  appTest('a revision has no balance and no payment', (app) async {
    await app.openOrder(Scenario.igorOrder);
    await app.see(app.id('orderDetails.revision'));
    await app.seeShown('Total');
    await app.seeShown(AppTester.whole(r'R\$.0,00'));
    await app.seeShown(
      'Revisão é sem cobrança. Desmarque a revisão para cobrar.',
    );
  });
}
