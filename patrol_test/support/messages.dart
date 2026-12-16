import 'app_tester.dart';
import 'scenario.dart';

const _created = 'settings.messages.SERVICE_ORDER_CREATED';

/// Steps shared by the WhatsApp tests, connected (`commercial_whatsapp`) or
/// not (`commercial_offline`).
extension Messages on AppTester {
  /// Opens Settings, where the message templates are.
  Future<void> openMessages() async {
    await go('/settings');
    await see(id('$_created.card'));
    await seeText('Mensagens');
  }

  /// Removes and puts back the `cliente` chip of the order created template,
  /// saves an edit and restores the default, checking each one after the
  /// screen loads the template again.
  Future<void> editAndRestoreCreatedTemplate() async {
    await see(id('$_created.body'));
    await see(id('$_created.preview'));
    const chip = '$_created.body.chip.0.cliente';
    await see(id(chip));
    await tapId(chip);
    await gone(id(chip));
    await tapId('$_created.placeholder.cliente');
    await see(id(chip));

    await append('$_created.body', ' Teste E2E');
    await seeShown(RegExp('Teste E2E'));
    await tapId('$_created.save');
    await _reopenMessages();
    await seeShown(RegExp('Teste E2E'));

    await tapId('$_created.restore');
    await tapId('$_created.restoreDialog.confirm');
    await _reopenMessages();
    await gone(shown(RegExp('Teste E2E')));
  }

  /// Leaves Settings and comes back, so the templates come from the API.
  Future<void> _reopenMessages() async {
    await go('/home');
    await see(id('home.newOrder'));
    await go('/settings');
    await see(id('$_created.preview'));
  }

  /// Goes from Mila's customer record to step 3 of a new order for her
  /// device.
  Future<void> openMilaNewOrder() async {
    await openCustomer('Mila Comercial', Scenario.milaCustomer);
    await tapId('customerDetail.newOrderButton');
    await see(id('newOrder.deviceStep'));
    await tapId('newOrder.selectDevice.AP-${Scenario.milaDevice}');
    await see(id('newOrder.problemInput'));
    await seeText('Dados da Ordem de Serviço');
  }

  /// Saves the new order of step 3 and opens its details.
  Future<void> submitNewOrder() async {
    await type('newOrder.problemInput', 'Não liga ao apertar o botão');
    await tapId('newOrder.submitOrderButton');
    await seeShown('OS aberta com sucesso!');
    await see(id('newOrder.dialogSummary'));
    await tapId('newOrder.dialogOpenOrder');
    await see(id('orderDetails.status'));
  }

  /// Opens the "Marcar OS como Pronto" dialog of the open order.
  Future<void> openReadyDialog() async {
    await tapId('orderDetails.status');
    await tapId('orderDetails.status.ready');
    await seeShown('Marcar OS como Pronto');
  }

  /// The automatic contact of Lia's order shows the "Automático" badge.
  Future<void> seeLiaAutomaticContact() async {
    await openOrder(Scenario.liaAutoOrder);
    await tapId('orderDetails.tab.contacts');
    await see(
      id('orderDetails.contact.automatedBadge.${Scenario.liaAutoContact}'),
    );
    await seeShown(RegExp('Automático'));
  }
}
