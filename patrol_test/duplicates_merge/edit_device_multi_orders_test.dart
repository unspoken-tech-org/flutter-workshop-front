import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_edit_device_multi_orders.yaml`.
void main() {
  appTest('editing a device with several orders warns first', (app) async {
    final warning = app.id('orderDetails.physicalDevice.multiOrderWarning');
    await app.openOrder(Scenario.xavierOrder);
    await app.tapId('orderDetails.editPhysicalDevice');
    await app.see(warning);
    await app.seeMatch('Este aparelho tem 2 OS.*');
    await app.seeMatch('.*Alterações em cores e dados físicos valem.*');
    await app.tapId('orderDetails.physicalDevice.cancel');
    await app.gone(warning);
  });
}
