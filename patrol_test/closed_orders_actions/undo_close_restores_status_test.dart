import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_undo_close_restores_status.yaml`.
void main() {
  appTest('undoing a delivery restores the previous status', (app) async {
    await app.openOrder(Scenario.flaviaOrder);
    await app.seeMatch(r'Desfazer encerramento \(3h .*min\)');
    await app.tapId('orderDetails.undoClosure');
    await app.tapId('orderDetails.undoClosure.confirm');
    await app.see(app.id('orderDetails.edit'));
    await app.seeMatch('.*Em andamento.*');
    await app.gone(app.id('orderDetails.statusLocked'));
    app.absent(
      app.shown(RegExp('OS-0*${Scenario.flaviaOrder} encerrada como Entregue')),
    );
    app.absent(app.shown('Data de saída'));
    await app.seeShown('Garantia: 30 dias após entrega');

    // Persisted: what shows up after a restart came from the API.
    await app.launch();
    await app.openOrder(Scenario.flaviaOrder);
    await app.seeMatch('.*Em andamento.*');
    await app.seeShown('Garantia: 30 dias após entrega');
  });
}
