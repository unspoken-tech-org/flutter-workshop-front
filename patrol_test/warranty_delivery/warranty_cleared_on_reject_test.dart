import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_warranty_cleared_on_reject.yaml`.
void main() {
  appTest('not approved clears the warranty and locks its field', (app) async {
    await app.openOrder(Scenario.otavioOrder);
    await app.seeText('Garantia: 90 dias após entrega');
    await app.tapId('orderDetails.status');
    await app.tapId('orderDetails.status.notApproved');
    await app.seeText('Sem garantia');
    await app.tapId('orderDetails.edit');
    await app.see(app.id('orderDetails.save'));
    await app.gone(app.id('orderDetails.warrantyDays'));
  });
}
