import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_closed_payments.yaml`.
///
/// A delivered order takes payments; a disposed one does not.
void main() {
  appTest('payments after closing depend on how the order closed', (app) async {
    final submit = app.id('orderDetails.paymentDialog.submit');
    await app.openOrder(Scenario.anaOrder);
    await app.tapId('orderDetails.addPayment');
    await app.see(submit);
    await app.tapId('orderDetails.paymentDialog.cancel');
    await app.gone(submit);

    await app.go('/home');
    await app.see(app.id('home.newOrder'));
    await app.openOrder(Scenario.carlaOrder);
    await app.tapId('orderDetails.addPayment');
    await app.settle();
    app.absent(submit);
  });
}
