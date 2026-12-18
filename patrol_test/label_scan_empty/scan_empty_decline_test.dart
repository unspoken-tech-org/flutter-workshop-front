import '../support/app_tester.dart';
import '../support/label_scan.dart';
import '../support/scenario.dart';

/// A1 (WORKS-167), fixture EMPTY: nothing read. "Agora não" hides the opt-in
/// card, "Tirar outra foto" opens the camera again and "Preencher
/// manualmente" goes back to the form.
void main() {
  appTest('an empty reading can decline the sample and retake', (app) async {
    await app.openNewDeviceForm('Lia Etiqueta', Scenario.lsReadCustomer);
    await app.type('newOrder.newDeviceSerial', 'DIGITADO-1');
    await app.scanLabel();

    await app.see(app.id('labelScan.sampleOptIn'));
    await app.tapId('labelScan.declineSample');
    await app.gone(app.id('labelScan.sampleOptIn'));
    app.absent(app.id('labelScan.sampleSaved'));

    await app.tapId('labelScan.retakePhoto');
    await app.see(app.id('labelCamera.shutter'));
    await app.tapId('labelCamera.shutter');
    await app.gone(app.id('labelCamera.shutter'));
    // A new reading: the card is back.
    await app.see(app.id('labelScan.sampleOptIn'));

    await app.tapId('labelScan.fillManually');
    await app.gone(app.id('labelScan.fillManually'));
    // What was typed before the scan stays.
    await app.seeValue('newOrder.newDeviceSerial', 'DIGITADO-1');
  });
}
