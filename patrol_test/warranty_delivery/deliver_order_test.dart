import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_deliver_confirm_warranty.yaml`.
void main() {
  appTest('confirms the delivery with and without warranty', (app) async {
    await app.openOrder(Scenario.lucasOrder);
    await app.tapId('orderDetails.status');
    await app.tapId('orderDetails.status.delivered');
    await app.seeText('Confirmar entrega');
    await app.seeText(
      RegExp('A garantia deste aparelho é de 90 dias e termina em'),
    );
    await app.tapId('orderDetails.confirmDelivery.confirm');
    await app.see(app.id('orderDetails.statusLocked'));
    await app.seeText(RegExp('Garantia: 90 dias · válida até'));

    await app.go('/home');
    await app.see(app.id('home.newOrder'));
    await app.openOrder(Scenario.mariaOrder);
    await app.tapId('orderDetails.status');
    await app.tapId('orderDetails.status.delivered');
    await app.seeText('Confirmar entrega');
    await app.seeText('Esta OS está sem garantia. Confirmar a entrega?');
    await app.tapId('orderDetails.confirmDelivery.confirm');
    await app.see(app.id('orderDetails.statusLocked'));
    await app.seeText('Sem garantia');
  });
}
