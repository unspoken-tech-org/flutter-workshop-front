import '../support/app_tester.dart';
import '../support/messages.dart';

/// Port of `workshop-e2e-stack/flows/f26_templates_notificacoes.yaml`.
///
/// With WhatsApp connected (the Fake WAHA of `waha-group.sh up`), the new
/// order and the ready order send their messages, and the contacts show them
/// as automatic.
void main() {
  appTest('sends the messages of a new and of a ready order', (app) async {
    await app.openMessages();
    await app.see(app.id('settings.messages.whatsapp.disconnect'));
    await app.see(app.id('settings.messages.whatsapp.status'));
    app.absent(app.id('settings.messages.whatsapp.blockedNotice'));
    await app.editAndRestoreCreatedTemplate();

    await app.openMilaNewOrder();
    await app.see(app.id('newOrder.notifyCustomer'));
    await app.see(app.id('newOrder.notifyPhone'));
    await app.tapId('newOrder.notifyCustomer');
    await app.gone(app.id('newOrder.notifyPhone'));
    await app.tapId('newOrder.notifyCustomer');
    await app.see(app.id('newOrder.notifyPhone'));
    await app.submitNewOrder();

    const ready = 'orderDetails.readyNotification';
    await app.openReadyDialog();
    await app.see(app.id('$ready.notifyCustomer'));
    await app.see(app.id('$ready.notifyPhone'));
    await app.see(app.id('$ready.preview'));
    await app.seeShown(RegExp('Mila Comercial'));
    await app.seeShown(RegExp('pronto para retirada'));
    await app.tapId('$ready.editMessage');
    await app.see(app.id('$ready.messageInput'));
    await app.see(app.id('$ready.messageInput.chip.0.cliente'));
    await app.tapId('$ready.placeholder.saldo');
    await app.tapId('$ready.messageInput.chip.4.saldo');
    await app.gone(app.id('$ready.messageInput.chip.4.saldo'));
    await app.tapId('$ready.confirm');
    await app.gone(app.id('$ready.confirm'));

    await app.tapId('orderDetails.tab.contacts');
    await app.see(app.id(RegExp(r'^orderDetails\.contact\.automatedBadge\.')));
    await app.seeShown(RegExp('Automático'));
    app.absent(app.id(RegExp(r'^orderDetails\.contact\.failedBadge\.')));
    app.absent(app.shown(RegExp('Falha no envio')));

    await app.seeLiaAutomaticContact();
  });
}
