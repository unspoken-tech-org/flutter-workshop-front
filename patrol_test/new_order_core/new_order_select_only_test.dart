import '../support/app_tester.dart';

/// Port of `workshop-e2e-stack/flows/f24_new_order_select_only.yaml`.
///
/// Type, brand and model take only an item picked from the list.
void main() {
  appTest('typed text without a pick does not go on', (app) async {
    await app.searchNewOrder('Gabi Lote A');
    await app.tap(app.customerCard('11988880005'));
    await app.tapId('newOrder.openNewDeviceForm');

    await app.type('newOrder.newDeviceType', 'Notebook');
    await app.tapId('newOrder.confirmNewDevice');
    await app.seeShown('Selecione um tipo de aparelho');
    app.absent(app.id('newOrder.problemInput'));

    await app.tapId('newOrder.newDeviceType.clear');
    await app.pick('newOrder.newDeviceType', 'Notebook');
    await app.type('newOrder.newDeviceBrand', 'Lenovo');
    await app.tapId('newOrder.confirmNewDevice');
    await app.seeShown('Selecione uma marca');
    app.absent(app.shown('Selecione um tipo de aparelho'));
    app.absent(app.id('newOrder.problemInput'));
  });
}
