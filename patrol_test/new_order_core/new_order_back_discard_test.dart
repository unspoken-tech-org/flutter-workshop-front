import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f29_new_order_back_discard.yaml`.
///
/// Back goes one step at a time and asks before dropping what was typed.
void main() {
  appTest('back in a new order asks before discarding', (app) async {
    final selectDevice = app.id(
      'newOrder.selectDevice.AP-${Scenario.talesDevice}',
    );
    final problem = app.id('newOrder.problemInput');
    final deviceStep = app.id('newOrder.openNewDeviceForm');
    const question = 'Descartar o que foi preenchido?';
    await app.searchNewOrder('Tales Lote A');
    await app.tapId('newOrder.customerCard.${Scenario.talesCustomer}');
    await app.tap(selectDevice);
    await app.see(problem);

    // Nothing typed: back without asking.
    await app.tapId('navigation.back');
    await app.see(deviceStep);
    app.absent(app.id('newOrder.discardDialog.keep'));

    await app.tap(selectDevice);
    await app.type('newOrder.problemInput', 'Tela trincada no canto');
    await app.tapId('navigation.back');
    await app.seeShown(question);
    await app.tapId('newOrder.discardDialog.keep');
    await app.see(problem);

    await app.tapId('navigation.back');
    await app.seeShown(question);
    await app.tapId('newOrder.discardDialog.discard');
    await app.see(deviceStep);
    await app.gone(problem);

    await app.tap(selectDevice);
    await app.see(problem);
    await app.tapId('navigation.back');
    await app.see(deviceStep);
    await app.tapId('navigation.back');
    await app.see(app.id('newOrder.customerSearch'));
    await app.tapId('navigation.back');
    await app.see(app.id('home.newOrder'));
  });
}
