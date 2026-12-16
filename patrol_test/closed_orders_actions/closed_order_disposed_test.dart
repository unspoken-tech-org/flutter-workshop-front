import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_closed_order_disposed.yaml`.
void main() {
  appTest('a disposed order opens no new order', (app) async {
    await app.openOrder(Scenario.carlaOrder);
    await app.seeShown(
      RegExp('OS-0*${Scenario.carlaOrder} encerrada como Descartado'),
    );
    await app.seeMatch('.*não permite abertura de nova OS.*');
    app.absent(app.id('orderDetails.openNewOrder'));
  });
}
