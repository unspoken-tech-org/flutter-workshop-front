import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_warranty_edit_lock.yaml`.
void main() {
  appTest('the warranty is editable only while the order is open', (app) async {
    await app.openOrder(Scenario.quiteriaOrder);
    await app.tapId('orderDetails.edit');
    await app.type('orderDetails.warrantyDays', '120');
    await app.tapId('orderDetails.save');
    await app.seeText('Garantia: 120 dias após entrega');

    // Not approved: the field is locked while editing.
    await app.tapId('orderDetails.status');
    await app.tapId('orderDetails.status.notApproved');
    await app.seeText('Sem garantia');
    await app.tapId('orderDetails.edit');
    await app.see(app.id('orderDetails.save'));
    await app.gone(app.id('orderDetails.warrantyDays'));
    await app.tapId('orderDetails.cancelEdit');

    // Disposed: the order closes, with neither editing nor warranty.
    await app.tapId('orderDetails.status');
    await app.tapId('orderDetails.status.disposed');
    await app.see(app.id('orderDetails.statusLocked'));
    await app.seeText('Sem garantia');
    await app.gone(app.id('orderDetails.edit'));
  });
}
