import '../support/app_tester.dart';

/// Port of `workshop-e2e-stack/flows/onda2_customer_notes.yaml`.
///
/// The customer note shows on the customer record, on step 1 of a new order
/// and on the order details, never on the customer list.
void main() {
  appTest('shows the customer note where the customer is handled', (app) async {
    const name = 'Nina Observação';
    const edited = 'Retira somente após 15h';
    await app.openCustomers();
    await app.tapId('customersList.addCustomer');
    await app.type('customerRegister.name', name);
    await app.type('customerRegister.cpf', '23233211376');
    await app.tapId('customerRegister.gender');
    await app.tapId('customerRegister.gender.Feminino');
    await app.type('customerRegister.mainPhone', '11977770010');
    await app.type(
      'customerRegister.notes',
      'Prefere contato por WhatsApp; só retira à tarde',
    );
    await app.tapId('customerRegister.submit');

    await app.seeShown(name);
    await app.see(app.id('customerDetail.notes'));
    await app.seeShown(RegExp('OBSERVAÇÃO'));
    await app.seeShown(
      RegExp('Prefere contato por WhatsApp; só retira à tarde'),
    );
    await app.tapId('customerDetail.editCustomer');
    await app.type('customerDetail.editNotes', edited);
    await app.tapId('customerDetail.saveEditCustomer');
    await app.seeShown(RegExp(edited));

    await app.openCustomers();
    await app.seeShown(RegExp(name));
    await app.gone(app.shown(RegExp(edited)));

    await app.go('/home');
    await app.openNewOrder();
    await app.type('newOrder.customerSearch', name);
    await app.seeShown(RegExp(edited));
    await app.tap(app.text(RegExp(r'97777-?0010')));

    await app.tapId('newOrder.openNewDeviceForm');
    await app.pick('newOrder.newDeviceType', 'Celular');
    await app.pick('newOrder.newDeviceBrand', 'Samsung');
    await app.pick(
      'newOrder.newDeviceModel',
      'Galaxy Note D14',
      option: 'Criar novo modelo: "Galaxy Note D14"',
    );
    await app.gone(app.text('Criar novo modelo: "Galaxy Note D14"'));
    await app.pick('newOrder.newDeviceColors', 'Preto');
    await app.tapId('newOrder.addDeviceLabel');
    await app.type('newOrder.newDeviceLabel', 'Etiqueta Nina D14');
    await app.tapId('newOrder.confirmNewDevice');
    await app.type('newOrder.problemInput', 'Conector solto');
    await app.tapId('newOrder.submitOrderButton');
    await app.tapId('newOrder.dialogOpenOrder');

    await app.see(app.id('orderDetails.status'));
    await app.see(app.id('orderDetails.customerNotes'));
    await app.seeShown(RegExp(edited));
  });
}
