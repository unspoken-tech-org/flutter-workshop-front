import '../support/app_tester.dart';
import '../support/label_scan.dart';
import '../support/scenario.dart';

/// A1 (WORKS-167), fixture PARTIAL: only the brand is read. The form is
/// filled with what was read and no opt-in card shows up.
void main() {
  appTest('a partial reading fills the form without the opt-in', (app) async {
    await app.openNewDeviceForm('Lia Etiqueta', Scenario.lsReadCustomer);
    await app.scanLabel();

    await app.seeValue('newOrder.newDeviceBrand', 'Brastemp');
    await app.settle();
    app.absent(app.id('labelScan.sampleOptIn'));
    app.absent(app.id('labelScan.fillManually'));
    app.absent(app.id(RegExp(r'^labelScan\.lowConfidence\.')));
    await app.seeValue('newOrder.newDeviceModel', '');
    await app.see(
      app.dropdownShows('newOrder.newDeviceVoltage', 'Não informado'),
    );
  });
}
