import '../support/app_tester.dart';
import '../support/proxy_mode.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/faults/f24_merge_502.yaml`.
///
/// A 502 on the merge endpoint shows the error and leaves both duplicated
/// devices and their orders intact.
void main() {
  appTest(
    'a 502 on merge keeps both duplicated devices intact',
    (app) async {
      const target = 'AP-${Scenario.tatianeTargetDevice}';
      await app.openCustomer('Tatiane Lote E', Scenario.tatianeCustomer);
      await app.see(app.id('customerDetail.duplicatesChip'));
      await app.tapId('customerDetail.duplicatesChip');
      await app.seeShown('Possíveis duplicados');
      await app.tapId('customerDetail.unifyButton.$target');
      await app.seeShown('Unificar aparelhos físicos');
      await app.tapId('customerDetail.unifyConfirm');

      await app.seeMatch(
        '.*(Erro interno|Tente novamente|Erro ao|Não foi possível).*',
      );

      // Reloading the customer record proves the merge did not persist.
      await app.launch();
      await app.openCustomer('Tatiane Lote E', Scenario.tatianeCustomer);
      await app.see(app.id('customerDetail.duplicatesChip'));
      await app.seeMatch('.*1 possível duplicado.*');
    },
    beforeLaunch: () => setProxyMode('502:POST:/merge'),
    afterTest: resetProxyMode,
  );
}
