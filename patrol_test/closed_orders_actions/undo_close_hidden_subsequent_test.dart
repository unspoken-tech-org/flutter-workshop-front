import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_undo_close_hidden_subsequent.yaml`.
void main() {
  appTest('no undo once the device has a later order', (app) async {
    await app.openOrder(Scenario.helenaOrder);
    await app.seeShown(
      RegExp('OS-0*${Scenario.helenaOrder} encerrada como Entregue'),
    );
    app.absent(app.id('orderDetails.undoClosure'));
    app.absent(app.matching('Desfazer encerramento.*'));
  });
}
