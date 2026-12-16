import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_merge_customer_sheet.yaml`.
void main() {
  appTest('merges duplicated devices from the customer record', (app) async {
    const target = 'AP-${Scenario.tatianeTargetDevice}';
    const source = 'AP-${Scenario.tatianeSourceDevice}';
    await app.openCustomer('Tatiane Lote E', Scenario.tatianeCustomer);
    await app.see(app.id('customerDetail.duplicatesChip'));
    await app.seeMatch('.*1 possível duplicado.*');
    await app.tapId('customerDetail.duplicatesChip');
    await app.seeShown('Possíveis duplicados');
    await app.seeMatch('.*2 registros com passagens em datas diferentes.*');
    await app.tapId('customerDetail.unifyButton.$target');
    await app.seeShown('Unificar aparelhos físicos');
    await app.see(app.id('customerDetail.unifyTarget.$target'));
    await app.see(app.id('customerDetail.unifyTarget.$source'));
    await app.seeMatch('.*Será copiado para $target: Etiqueta.*');
    await app.seeMatch('.*SN-E2E-45.*');
    await app.tapId('customerDetail.unifyConfirm');

    // The merged device is gone; the target keeps both orders.
    await app.seeShown('Identificação: Fita azul');
    await app.seeShown('Nº de série: SN-E2E-45');
    await app.seeShown('Risco na lateral');
    await app.seeShown('Histórico completo de OS (2)');
    await app.see(
      app.id('customerDetail.orderItem.${Scenario.tatianeTargetOrder}'),
    );
    await app.see(
      app.id('customerDetail.orderItem.${Scenario.tatianeSourceOrder}'),
    );

    // Persisted: what shows up after a restart came from the API.
    await app.launch();
    await app.openCustomer('Tatiane Lote E', Scenario.tatianeCustomer);
    await app.seeShown('Identificação: Fita azul');
    await app.seeShown('Nº de série: SN-E2E-45');
    await app.seeShown(RegExp(r'Histórico\s*2'));
  });
}
