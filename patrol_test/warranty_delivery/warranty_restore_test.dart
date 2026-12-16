import '../support/app_tester.dart';
import '../support/scenario.dart';

/// Port of `workshop-e2e-stack/flows/f24_warranty_restore_from_not_approved.yaml`.
void main() {
  appTest(
    'leaving not approved restores the warranty; delivering keeps the origin',
    (app) async {
      final origin = RegExp('Origem: OS-0*${Scenario.paulaOrigin}');
      await app.openOrder(Scenario.paulaOrder);
      await app.seeText('Garantia: 60 dias após entrega');
      await app.seeText(origin);
      await app.tapId('orderDetails.status');
      await app.tapId('orderDetails.status.notApproved');
      await app.seeText('Sem garantia');
      await app.tapId('orderDetails.status');
      await app.tapId('orderDetails.status.inProgress');
      await app.seeText('Garantia: 60 dias após entrega');

      await app.tapId('orderDetails.status');
      await app.tapId('orderDetails.status.delivered');
      await app.seeText('Confirmar entrega');
      await app.seeText(
        RegExp('A garantia deste aparelho é de 60 dias e termina em'),
      );
      await app.tapId('orderDetails.confirmDelivery.confirm');
      await app.see(app.id('orderDetails.statusLocked'));
      await app.seeText(origin);
      await app.seeText(RegExp('Garantia: 60 dias · válida até'));

      // Persisted: what shows up after a restart came from the API.
      await app.launch();
      await app.openOrder(Scenario.paulaOrder);
      await app.see(app.id('orderDetails.statusLocked'));
      await app.seeText(origin);
      await app.seeText(RegExp('Garantia: 60 dias · válida até'));
    },
  );
}
