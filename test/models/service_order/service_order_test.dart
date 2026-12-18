import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';

void main() {
  group('ServiceOrderCustomerDevice.voltage', () {
    test('lê a tensão nullable da resposta da OS', () {
      final device = ServiceOrderCustomerDevice.fromJson({
        'id': 501,
        'code': 'AP-501',
        'type': 'Televisor',
        'brand': 'Samsung',
        'model': 'UN50',
        'colors': ['Preto'],
        'voltage': 'BIVOLT',
      });

      expect(device.voltage, DeviceVoltage.bivolt);
    });

    test('respostas antigas sem voltage ou com null seguem válidas', () {
      final legacy = ServiceOrderCustomerDevice.fromJson({
        'id': 501,
        'code': 'AP-501',
        'type': 'Televisor',
        'brand': 'Samsung',
        'model': 'UN50',
        'colors': ['Preto'],
      });
      final explicitNull = ServiceOrderCustomerDevice.fromJson({
        'id': 502,
        'type': 'Televisor',
        'brand': 'Samsung',
        'model': 'UN50',
        'voltage': null,
      });

      expect(legacy.voltage, isNull);
      expect(explicitNull.voltage, isNull);
    });
  });
}
