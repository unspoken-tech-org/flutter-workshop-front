import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_merge_overlap_409.yaml`.
///
/// The API's 409 for a manual merge is checked by onda2_lote_e.sh.
void main() {
  appTest('devices with overlapping orders are not duplicates', (app) async {
    await app.openCustomer('Ursula Lote E', Scenario.ursulaECustomer);
    for (final device in [Scenario.ursulaDeviceA, Scenario.ursulaDeviceB]) {
      await app.see(app.id('customerDetail.device.AP-$device.openOrderBadge'));
    }
    await app.seeShown(
      RegExp('Na oficina \\(OS-0*${Scenario.ursulaOrderA}\\)'),
    );
    await app.seeShown(
      RegExp('Na oficina \\(OS-0*${Scenario.ursulaOrderB}\\)'),
    );
    await app.gone(app.id('customerDetail.duplicatesChip'));
  });
}
