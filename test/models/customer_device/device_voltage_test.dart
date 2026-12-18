import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';

void main() {
  group('DeviceVoltage', () {
    test('mapeia cada valor do enum para o rótulo exibido', () {
      expect(DeviceVoltage.v127.apiValue, 'V127');
      expect(DeviceVoltage.v127.label, '127V');
      expect(DeviceVoltage.v220.apiValue, 'V220');
      expect(DeviceVoltage.v220.label, '220V');
      expect(DeviceVoltage.bivolt.apiValue, 'BIVOLT');
      expect(DeviceVoltage.bivolt.label, 'Bivolt');
      expect(DeviceVoltage.batteryDc.apiValue, 'BATTERY_DC');
      expect(DeviceVoltage.batteryDc.label, 'Bateria/DC');

      expect(DeviceVoltage.displayLabel(DeviceVoltage.v127), '127V');
      expect(DeviceVoltage.displayLabel(DeviceVoltage.v220), '220V');
      expect(DeviceVoltage.displayLabel(DeviceVoltage.bivolt), 'Bivolt');
      expect(DeviceVoltage.displayLabel(DeviceVoltage.batteryDc), 'Bateria/DC');
      expect(DeviceVoltage.displayLabel(null), 'Não informado');
    });

    test('fromApiValue aceita só os literais do enum', () {
      for (final voltage in DeviceVoltage.values) {
        expect(
          DeviceVoltage.fromApiValue(voltage.apiValue),
          same(voltage),
          reason: voltage.apiValue,
        );
      }
      expect(DeviceVoltage.fromApiValue(null), isNull);
      expect(DeviceVoltage.fromApiValue(''), isNull);
      expect(DeviceVoltage.fromApiValue('127V'), isNull);
      expect(DeviceVoltage.fromApiValue('INVALID'), isNull);
    });
  });
}
