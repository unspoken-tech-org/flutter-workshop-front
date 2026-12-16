import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `e2e-maestro/flows/f24_duplicate_physical_device.yaml`.
void main() {
  appTest('"same device" creates a new one and goes on to its order', (
    app,
  ) async {
    await app.openCustomer('Sofia Lote E', Scenario.sofiaCustomer);
    await app.tapId(
      'customerDetail.device.AP-${Scenario.sofiaDevice}.addSimilar',
    );
    await app.see(app.id('customerDetail.duplicateModal.label'));
    await app.seeMatch('(?i).*samsung galaxy a30.*');
    await app.see(app.id('customerDetail.duplicateModal.colors'));
    await app.type('customerDetail.duplicateModal.label', 'Segunda unidade');
    await app.type('customerDetail.duplicateModal.serialNumber', 'SN-E2E-99');
    // Adds Azul to the inherited Preto.
    await app.type('customerDetail.duplicateModal.colors', 'Azul');
    await app.tap(app.matching('.*Criar nova cor.*Azul.*'));
    await app.tapId('customerDetail.duplicateModal.confirm');

    await app.see(app.id('newOrder.problemInput'));
    await app.seeShown('Passo 3 — Dados da Ordem de Serviço');
    await app.seeMatch('.*Cliente: Sofia Lote E.*');
    await app.seeMatch('.*Identificação: Segunda unidade.*');
    await app.type('newOrder.problemInput', 'Não liga');
    await app.tapId('newOrder.submitOrderButton');
    await app.seeShown('OS aberta com sucesso!');
    await app.see(app.id('newOrder.dialogSummary'));
    await app.tapId('newOrder.dialogOpenOrder');
    await app.see(app.id('orderDetails.status'));

    await app.openCustomerById(Scenario.sofiaCustomer);
    await app.seeShown('Identificação: Segunda unidade');
    await app.seeShown('Nº de série: SN-E2E-99');
    await app.seeMatch('.*(Preto/Azul|Azul/Preto).*');
    // Only the new device has an order.
    await app.seeShown('Ver todas as OS (1)');
    await app.seeMatch('.*Não liga.*');
  });
}
