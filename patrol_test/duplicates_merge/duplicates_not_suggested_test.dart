import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_duplicates_not_suggested.yaml`.
void main() {
  appTest('devices with different labels are not duplicates', (app) async {
    await app.openCustomer('Vera Lote E', Scenario.veraCustomer);
    await app.seeShown('Identificação: Azul');
    await app.seeShown('Identificação: Verde');
    await app.gone(app.id('customerDetail.duplicatesChip'));
  });
}
