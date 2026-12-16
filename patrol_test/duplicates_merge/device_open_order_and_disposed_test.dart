import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_device_open_order_and_disposed.yaml`.
///
/// A device with an open order, or disposed, takes no new order.
void main() {
  appTest('a device in the workshop or disposed cannot be picked', (app) async {
    const open = 'AP-${Scenario.renataOpenDevice}';
    const disposed = 'AP-${Scenario.renataDisposedDevice}';
    await app.openCustomer('Renata Lote E', Scenario.renataCustomer);
    await app.see(app.id('customerDetail.device.$open.openOrderBadge'));
    await app.seeShown(
      RegExp('Na oficina \\(OS-0*${Scenario.renataOpenOrder}\\)'),
    );
    await app.see(app.id('customerDetail.device.$disposed.disposedBadge'));
    await app.seeShown('Descartado');
    await app.see(app.id('customerDetail.device.$disposed.addSimilar'));

    await app.tapId('customerDetail.newOrderButton');
    await app.see(app.id('newOrder.openExistingOrder.$open'));
    await app.seeShown(RegExp('Ver OS-0*${Scenario.renataOpenOrder}'));
    app.absent(app.id('newOrder.selectDevice.$open'));
    await app.see(app.id('newOrder.cloneDevice.$disposed'));
    app.absent(app.id('newOrder.selectDevice.$disposed'));

    await app.tapId('newOrder.deviceCard.$open');
    await app.gone(app.id('newOrder.problemInput'));
    await app.see(app.id('newOrder.deviceStep'));

    await app.tapId('newOrder.openExistingOrder.$open');
    await app.see(app.id('orderDetails.status'));
  });
}
