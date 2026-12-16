import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_deliver_cancel.yaml`.
void main() {
  appTest('cancelling the delivery keeps the order status', (app) async {
    await app.openOrder(Scenario.nandoOrder);
    await app.tapId('orderDetails.status');
    await app.tapId('orderDetails.status.delivered');
    await app.seeText('Confirmar entrega');
    await app.tapId('orderDetails.confirmDelivery.cancel');
    await app.gone(app.text('Confirmar entrega'));
    await app.see(app.id('orderDetails.status'));
    await app.seeText(RegExp('Pronto'));
    await app.seeText('Garantia: 90 dias após entrega');
  });
}
