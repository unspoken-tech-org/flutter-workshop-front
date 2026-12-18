import '../support/app_tester.dart';
import '../support/label_scan.dart';
import '../support/scenario.dart';

/// A1 (WORKS-167), fixture BLURRY with sample collection and the stack S3 on:
/// the opt-in card saves the photo; "Preencher manualmente" keeps the form.
void main() {
  appTest('a blurry label offers to save the photo', (app) async {
    await app.openNewDeviceForm('Lia Etiqueta', Scenario.lsReadCustomer);
    await app.scanLabel();

    await app.see(app.id('labelScan.sampleOptIn'));
    await app.see(app.id('labelScan.declineSample'));
    await app.see(app.id('labelScan.fillManually'));
    await app.see(app.id('labelScan.retakePhoto'));
    await app.tapId('labelScan.saveSample');
    await app.see(app.id('labelScan.sampleSaved'));
    app.absent(app.id('labelScan.sampleError'));

    await app.tapId('labelScan.fillManually');
    await app.gone(app.id('labelScan.fillManually'));
    await app.see(app.id('newOrder.scanLabel'));
    await app.seeValue('newOrder.newDeviceBrand', '');
    await app.seeValue('newOrder.newDeviceType', '');
  });
}
