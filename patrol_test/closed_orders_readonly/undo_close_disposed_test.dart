import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_undo_close_disposed.yaml`.
void main() {
  appTest('undoing a disposal reopens the order', (app) async {
    final closed = RegExp(
      'OS-0*${Scenario.gabrielOrder} encerrada como Descartado',
    );
    await app.openOrder(Scenario.gabrielOrder);
    await app.seeShown(closed);
    await app.tapId('orderDetails.undoClosure');
    await app.seeMatch(r'.*volta para "Pronto".*');
    await app.tapId('orderDetails.undoClosure.confirm');
    await app.see(app.id('orderDetails.edit'));
    await app.seeMatch('.*Pronto.*');
    await app.gone(app.shown(closed));
    await app.seeShown('Garantia: 90 dias após entrega');
  });
}
