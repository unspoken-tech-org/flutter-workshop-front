import '../support/app_tester.dart';

/// Port of `e2e-maestro/flows/sad_customer_register_validation.yaml`.
void main() {
  appTest('an empty customer form is not sent', (app) async {
    await app.openCustomers();
    await app.tapId('customersList.addCustomer');
    await app.tapId('customerRegister.submit');
    await app.seeShown('Por favor, selecione o sexo');
    await app.see(app.id('customerRegister.submit'));
  });
}
