import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
import 'package:flutter_workshop_front/models/types_brands_models/type_brand_model_input.dart';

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

    test('envia a tensão do newDevice quando informada', () {
      final input = CreateServiceOrderInput(
        newDevice: NewDeviceForOrderInput(
          customerId: 15,
          typeBrandModel: TypeBrandModelInput(
            type: 'aspirador vertical',
            brand: 'electrolux',
            model: 'erg22',
          ),
          colors: const ['preto'],
          voltage: DeviceVoltage.v127,
        ),
        problem: 'Não liga',
      );

      final newDevice = input.toJson()['newDevice'] as Map<String, dynamic>;
      expect(newDevice['voltage'], 'V127');
    });

    test('omite a tensão do newDevice quando null', () {
      final input = CreateServiceOrderInput(
        newDevice: NewDeviceForOrderInput(
          customerId: 15,
          typeBrandModel: TypeBrandModelInput(
            type: 'aspirador vertical',
            brand: 'electrolux',
            model: 'erg22',
          ),
          colors: const ['preto'],
        ),
        problem: 'Não liga',
      );

      final newDevice = input.toJson()['newDevice'] as Map<String, dynamic>;
      expect(newDevice.containsKey('voltage'), isFalse);
    });
  });
}
