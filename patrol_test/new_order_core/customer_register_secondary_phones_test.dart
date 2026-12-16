import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_customer_register_secondary_phones.yaml`.
void main() {
  appTest('registers a customer with up to 3 secondary phones', (app) async {
    await app.openCustomers();
    await app.tapId('customersList.addCustomer');
    await app.type('customerRegister.name', 'Helena Lote A');
    await app.type('customerRegister.cpf', Scenario.newCustomerCpf);
    await app.tapId('customerRegister.gender');
    await app.tapId('customerRegister.gender.Feminino');
    await app.type('customerRegister.mainPhone', '11977770000');
    await app.addSecondaryPhones([
      ('Trabalho', '11977770001'),
      ('Recado', '11977770002'),
      ('Esposa', '11977770003'),
    ]);
    app.absent(app.id('secondaryPhone.add'));
    await app.tapId('customerRegister.submit');

    await app.seeShown('Helena Lote A');
    await app.gone(app.id('customerRegister.submit'));
    for (final text in [
      'Trabalho',
      '(11) 97777-0001',
      'Recado',
      '(11) 97777-0002',
      'Esposa',
      '(11) 97777-0003',
    ]) {
      await app.seeShown(text);
    }

    await app.openOnlyCustomer('Helena Lote A');
    for (final phone in ['0001', '0002', '0003']) {
      await app.seeShown('(11) 97777-$phone');
    }
  });
}
