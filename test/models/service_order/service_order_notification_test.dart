import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_notification.dart';

void main() {
  group('StatusChangeNotification.toJson', () {
    test('envia telefone e mensagem editada quando notifica', () {
      const notification = StatusChangeNotification(
        notifyCustomer: true,
        notifyPhoneId: 12,
        customMessage: '  Pode retirar até sexta.  ',
      );

      expect(notification.toJson(), {
        'notifyCustomer': true,
        'notifyPhoneId': 12,
        'customMessage': 'Pode retirar até sexta.',
      });
    });

    test('omite telefone e mensagem quando o envio é recusado', () {
      const notification = StatusChangeNotification(
        notifyCustomer: false,
        notifyPhoneId: 12,
        customMessage: 'x',
      );

      expect(notification.toJson(), {'notifyCustomer': false});
    });

    test('omite customMessage vazia (usa o template)', () {
      const notification = StatusChangeNotification(
        notifyCustomer: true,
        customMessage: '   ',
      );

      expect(notification.toJson(), {'notifyCustomer': true});
    });
  });
}
