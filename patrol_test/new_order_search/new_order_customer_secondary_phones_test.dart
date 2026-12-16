import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_new_order_customer_secondary_phones.yaml`.
void main() {
  appTest('a quick customer of a new order keeps its secondary phones', (
    app,
  ) async {
    await app.openNewOrder();
    await app.tapId('newOrder.toggleQuickCustomer');
    await app.type('newOrder.quickCustomerName', 'Igor Balcao B7');
    await app.type('newOrder.quickCustomerPhone', '11966660000');
    await app.type('newOrder.quickCustomerDoc', Scenario.quickCustomerCpf);
    await app.tapId('newOrder.quickCustomerGender');
    await app.tapId('newOrder.quickCustomerGender.Masculino');
    await app.addSecondaryPhones([
      ('Comercial', '11966660001'),
      ('Casa', '11966660002'),
      ('Recado', '11966660003'),
    ]);
    await app.tapId('newOrder.quickCustomerSubmit');
    await app.see(app.id('newOrder.newDeviceType'));
    await app.seeShown('Aparelho de Igor Balcao B7');
    app.absent(app.id('newOrder.openNewDeviceForm'));

    await app.openOnlyCustomer('Igor Balcao B7');
    for (final phone in ['0001', '0002', '0003']) {
      await app.seeShown('(11) 96666-$phone');
    }
  });
}
