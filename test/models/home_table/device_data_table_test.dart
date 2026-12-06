import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/home_table/device_data_table.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

void main() {
  group('DeviceDataTable.fromJson', () {
    test('aceita status desconhecido sem lançar', () {
      final model = DeviceDataTable.fromJson({
        'deviceId': 10,
        'customerId': 20,
        'customerName': 'Maria',
        'type': 'TV',
        'brand': 'LG',
        'model': 'OLED',
        'status': 'NOVO_STATUS_API',
        'problem': 'Não liga',
        'hasUrgency': false,
        'hasRevision': false,
        'entryDate': '2026-01-01T10:00:00',
      });

      expect(model.status, StatusEnum.unknown);
    });
  });
}
