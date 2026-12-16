import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_contact_to_delivered.yaml`.
///
/// A contact with the device delivered asks to confirm the delivery.
void main() {
  appTest('a contact can deliver the order', (app) async {
    await app.openOrder(Scenario.joanaOrder);
    await app.tapId('orderDetails.tab.contacts');
    await app.tapId('orderDetails.addContact');
    await app.tapId('orderDetails.contactDialog.deviceStatus');
    await app.tapId('orderDetails.contactDialog.deviceStatus.ENTREGUE');
    await app.type(
      'orderDetails.contactDialog.conversation',
      'Tentativa cancelada E2E',
    );
    await app.tapId('orderDetails.contactDialog.save');
    await app.seeShown('Confirmar entrega');
    await app.tapId('orderDetails.confirmDelivery.cancel');
    await app.see(app.id('orderDetails.addContact'));
    await app.seeMatch('Não foram encontrados contatos.*');
    await app.see(app.id('orderDetails.status'));

    await app.tapId('orderDetails.addContact');
    await app.tapId('orderDetails.contactDialog.type');
    await app.tapId('orderDetails.contactDialog.type.ligacao');
    await app.tapId('orderDetails.contactDialog.phone');
    await app.tapId('orderDetails.contactDialog.phone.(11) 97777-0013');
    await app.tapId('orderDetails.contactDialog.deviceStatus');
    await app.tapId('orderDetails.contactDialog.deviceStatus.ENTREGUE');
    await app.type(
      'orderDetails.contactDialog.conversation',
      'Cliente retirou o aparelho E2E',
    );
    await app.tapId('orderDetails.contactDialog.save');
    await app.seeShown('Confirmar entrega');
    await app.seeMatch(
      '.*A garantia deste aparelho é de 90 dias e termina em.*',
    );
    await app.tapId('orderDetails.confirmDelivery.confirm');
    await app.see(app.id('orderDetails.statusLocked'));
    await app.seeMatch('.*Garantia: 90 dias · válida até.*');

    // Persisted: what shows up after a restart came from the API.
    await app.launch();
    await app.openOrder(Scenario.joanaOrder);
    await app.tapId('orderDetails.tab.contacts');
    await app.seeMatch('.*Cliente retirou o aparelho E2E.*');
    app.absent(app.matching('.*Tentativa cancelada E2E.*'));
    app.absent(app.id('orderDetails.addContact'));
    await app.see(app.id('orderDetails.statusLocked'));
  });
}
