import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';

void main() {
  group('UpdateCustomerDeviceInput (F11)', () {
    test('serializes only provided editable physical device fields', () {
      const input = UpdateCustomerDeviceInput(
        label: 'TV da sala',
        serialNumber: 'SN-999',
      );

      final json = input.toJson();

      expect(json, {'label': 'TV da sala', 'serialNumber': 'SN-999'});
      expect(json.containsKey('customerId'), isFalse);
      expect(json.containsKey('orderCount'), isFalse);
      expect(json.containsKey('disposed'), isFalse);
      expect(json.containsKey('voltage'), isFalse);
    });

    test('envia o enum para definir a tensão', () {
      const input = UpdateCustomerDeviceInput(voltage: DeviceVoltage.bivolt);

      expect(input.toJson(), {'voltage': 'BIVOLT'});
    });

    test('envia string vazia para limpar a tensão para null', () {
      const input = UpdateCustomerDeviceInput(clearVoltage: true);

      expect(input.toJson(), {'voltage': ''});
    });
  });
}
