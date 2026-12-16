import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_closed_payment_add.yaml`.
void main() {
  appTest('adds a payment to a closed order', (app) async {
    const receivedBy = 'Recebido por Carlos Silva';
    await app.openOrder(Scenario.iaraOrder);
    await app.see(app.id('orderDetails.addPayment'));
    await app.seeShown('Nenhum pagamento registrado');
    await app.tapId('orderDetails.addPayment');
    await app.tapId('orderDetails.paymentDialog.category');
    await app.tapId('orderDetails.paymentDialog.category.service');
    await app.tapId('orderDetails.paymentDialog.type');
    await app.tapId('orderDetails.paymentDialog.type.pix');
    await app.type('orderDetails.paymentDialog.value', '5000');
    await app.tapId('orderDetails.paymentDialog.receivedBy');
    await app.tapId('orderDetails.paymentDialog.receivedBy.Carlos Silva');
    await app.tapId('orderDetails.paymentDialog.submit');
    await app.gone(app.id('orderDetails.paymentDialog.submit'));
    await app.seeShown(receivedBy);
    await app.seeMatch('.*50,00.*');
    await app.seeShown('Pix');

    // Persisted: what shows up after a restart came from the API.
    await app.launch();
    await app.openOrder(Scenario.iaraOrder);
    await app.seeShown(receivedBy);
    await app.seeMatch('.*50,00.*');
    await app.seeShown('Pix');
  });
}
