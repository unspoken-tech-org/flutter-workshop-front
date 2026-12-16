import '../support/app_tester.dart';
import '../support/messages.dart';

/// Port of `workshop-e2e-stack/flows/f26_templates_bloqueados.yaml`.
///
/// With WhatsApp disconnected (the noop provider of the E2E API), the
/// templates can still be edited, but the new order and the ready order send
/// nothing.
void main() {
  appTest('blocks the messages while WhatsApp is disconnected', (app) async {
    await app.openMessages();
    await app.see(app.id('settings.messages.whatsapp.blockedNotice'));
    await app.editAndRestoreCreatedTemplate();

    await app.openMilaNewOrder();
    await app.see(app.id('newOrder.notifyCustomer'));
    await app.see(app.id('newOrder.notifyBlocked'));
    await app.seeShown(RegExp('WhatsApp desconectado'));
    app.absent(app.id('newOrder.notifyPhone'));
    await app.submitNewOrder();

    const ready = 'orderDetails.readyNotification';
    await app.openReadyDialog();
    await app.see(app.id('$ready.notifyCustomer'));
    await app.see(app.id('$ready.notifyBlocked'));
    await app.seeShown(RegExp('WhatsApp desconectado'));
    app.absent(app.id('$ready.notifyPhone'));
    app.absent(app.id('$ready.preview'));
    app.absent(app.id('$ready.editMessage'));
    await app.tapId('$ready.confirm');
    await app.gone(app.id('$ready.confirm'));

    await app.tapId('orderDetails.tab.contacts');
    await app.seeMatch('Não foram encontrados contatos.*');

    await app.seeLiaAutomaticContact();
  });
}
