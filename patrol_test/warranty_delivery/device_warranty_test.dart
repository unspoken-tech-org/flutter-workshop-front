import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_device_warranty_last_delivered.yaml`.
void main() {
  appTest('the device warranty comes from its last delivered order', (
    app,
  ) async {
    await app.openOrder(Scenario.rafaelOrder);
    await app.tapId('orderDetails.status');
    await app.tapId('orderDetails.status.delivered');
    await app.seeText('Confirmar entrega');
    await app.tapId('orderDetails.confirmDelivery.confirm');
    await app.see(app.id('orderDetails.statusLocked'));
    await app.tapId('orderDetails.customerLink');
    await app.seeText('Rafael Lote C');
    await app.seeText(RegExp('Garantia até'));
  });
}
