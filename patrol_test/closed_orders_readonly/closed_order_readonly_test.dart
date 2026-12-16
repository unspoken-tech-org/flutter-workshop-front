import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_closed_order_readonly.yaml`.
void main() {
  appTest('a closed order is read-only', (app) async {
    await app.openOrder(Scenario.anaOrder);
    await app.seeShown(
      RegExp('OS-0*${Scenario.anaOrder} encerrada como Entregue'),
    );
    await app.see(app.id('orderDetails.statusLocked'));
    app.absent(app.id('orderDetails.edit'));
    app.absent(app.id('orderDetails.save'));
    app.absent(app.id('orderDetails.editAccessories'));
  });
}
