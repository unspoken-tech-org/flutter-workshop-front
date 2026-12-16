import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_closed_contacts.yaml`.
void main() {
  appTest('a closed order takes no new contact', (app) async {
    await app.openOrder(Scenario.anaOrder);
    await app.tapId('orderDetails.tab.contacts');
    await app.seeMatch('Não foram encontrados contatos.*');
    app.absent(app.id('orderDetails.addContact'));

    await app.go('/home');
    await app.see(app.id('home.newOrder'));
    await app.openOrder(Scenario.eduOrder);
    await app.tapId('orderDetails.tab.contacts');
    await app.see(app.id('orderDetails.addContact'));
  });
}
