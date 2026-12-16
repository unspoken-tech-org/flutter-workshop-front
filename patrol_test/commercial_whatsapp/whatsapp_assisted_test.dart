import '../support/app_tester.dart';

/// Port of `workshop-e2e-stack/flows/f26_whatsapp_registro_assistido.yaml`.
///
/// WhatsApp shortcuts per phone, and the contact dialog filled with the
/// defaults of an assisted record. The shortcuts are not tapped: they open
/// the browser.
void main() {
  appTest('offers WhatsApp per phone and records an assisted contact', (
    app,
  ) async {
    await app.openCustomer('Ana Beatriz', '1');
    await app.see(app.id('customerDetail.whatsapp.1'));
    await app.see(app.id('customerDetail.whatsapp.2'));

    await app.openOrder('2');
    await app.see(app.id('orderDetails.whatsapp.1'));
    await app.gone(app.id('orderDetails.whatsapp.2'));
    await app.tapId('orderDetails.phones.toggle');
    await app.see(app.id('orderDetails.whatsapp.2'));

    await app.tapId('orderDetails.tab.contacts');
    await app.tapId('orderDetails.addContact');
    await app.see(app.id('orderDetails.contactDialog.type'));
    await app.seeShown('Registrar contato');
    await app.seeShown(RegExp('Celular Principal'));
    await app.type(
      'orderDetails.contactDialog.conversation',
      'Registro assistido E2E',
    );
    await app.tapId('orderDetails.contactDialog.save');
    // The tab label holds the count: Maestro reads "Contatos2".
    await app.seeMatch(r'Contatos\s*2');
    await app.see(app.id(RegExp(r'^orderDetails\.contact\.phoneLabel\.')));
    await app.see(app.id(RegExp(r'^orderDetails\.contact\.edit\.')));
  });
}
