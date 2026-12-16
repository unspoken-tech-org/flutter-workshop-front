import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f25_customer_gender_sheet.yaml`.
void main() {
  appTest('edits the gender of a CPF customer; a CNPJ has none', (app) async {
    final gender = app.id('customerDetail.gender');
    await app.openCustomer('Paulo Sexo Ficha', Scenario.genderCpfCustomer);
    await app.see(gender);
    await app.seeShown(RegExp('Masculino'));
    await app.tapId('customerDetail.editCustomer');
    await app.see(app.id('customerDetail.saveEditCustomer'));
    await app.tap(gender);
    await app.tapId('customerDetail.gender.Feminino');
    await app.tapId('customerDetail.saveEditCustomer');
    await app.gone(app.id('customerDetail.saveEditCustomer'));
    await app.seeShown(RegExp('Feminino'));

    // Persisted: what shows up after a restart came from the API.
    await app.launch();
    await app.openCustomerById(Scenario.genderCpfCustomer);
    await app.seeShown(RegExp('Feminino'));

    // A CNPJ in place of the CPF locks the gender; cancelling keeps the data.
    await app.tapId('customerDetail.editCustomer');
    await app.type('customerDetail.editCpf', Scenario.numericCnpj);
    await app.seeShown('Não se aplica a CNPJ');
    await app.tapId('customerDetail.cancelEditCustomer');
    await app.gone(app.id('customerDetail.cancelEditCustomer'));
    await app.seeShown(RegExp('Feminino'));

    // A CNPJ customer shows "—" and the field is locked.
    await app.openCustomer('Oficina Alfa Ltda', Scenario.numericCnpjCustomer);
    await app.see(gender);
    await app.seeShown(RegExp('Sexo.*—', dotAll: true));
    await app.tapId('customerDetail.editCustomer');
    await app.see(app.id('customerDetail.saveEditCustomer'));
    await app.seeShown('Não se aplica a CNPJ');
    await app.tapId('customerDetail.cancelEditCustomer');
  });
}
