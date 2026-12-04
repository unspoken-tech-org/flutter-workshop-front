import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';

void main() {
  group('CreateServiceOrderInput.toJson (notificação automática)', () {
    test('omite os campos de notificação quando não informados', () {
      const input = CreateServiceOrderInput(
        customerDeviceId: 501,
        problem: 'Não liga',
      );

      final json = input.toJson();
      expect(json.containsKey('notifyCustomer'), isFalse);
      expect(json.containsKey('notifyPhoneId'), isFalse);
    });

    test('envia notifyCustomer e notifyPhoneId quando notifica', () {
      const input = CreateServiceOrderInput(
        customerDeviceId: 501,
        problem: 'Não liga',
        notifyCustomer: true,
        notifyPhoneId: 7,
      );

      final json = input.toJson();
      expect(json['notifyCustomer'], isTrue);
      expect(json['notifyPhoneId'], 7);
    });

    test('envia apenas notifyCustomer=false quando o usuário desmarca', () {
      const input = CreateServiceOrderInput(
        customerDeviceId: 501,
        problem: 'Não liga',
        notifyCustomer: false,
        notifyPhoneId: 7,
      );

      final json = input.toJson();
      expect(json['notifyCustomer'], isFalse);
      expect(json.containsKey('notifyPhoneId'), isFalse);
    });
  });
}
