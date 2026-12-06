import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/device_customer.dart';

Map<String, dynamic> _json() => {
  'deviceId': 5,
  'customerId': 2,
  'customerName': 'Maria Teste',
  'deviceStatus': 'EM_ANDAMENTO',
  'brandName': 'MarcaTeste',
  'modelName': 'ModeloX',
  'typeName': 'Celular',
  'technicianId': 1,
  'technicianName': 'Tecnico',
  'problem': 'Tela quebrada',
  'budget': 'Troca de tela',
  'budgetFee': 0.0,
  'serviceValue': 450.0,
  'deviceColors': ['Preto'],
  'hasUrgency': false,
  'revision': false,
  'entryDate': '2026-11-22T09:05:59.877558',
  'lastUpdate': '2026-11-25T09:05:59.877558',
  'customerPhones': <dynamic>[],
  'customerContacts': <dynamic>[],
  'otherDevices': <dynamic>[],
  'payments': <dynamic>[],
};

void main() {
  group('DeviceCustomer.fromJson', () {
    test('aceita observation ausente (API omite campos nulos)', () {
      final device = DeviceCustomer.fromJson(_json());

      expect(device.deviceId, 5);
      expect(device.observation, '');
    });

    test('aceita observation nula', () {
      final device = DeviceCustomer.fromJson(_json()..['observation'] = null);

      expect(device.observation, '');
    });

    test('mantém observation preenchida', () {
      final device = DeviceCustomer.fromJson(
        _json()..['observation'] = 'Obs inicial',
      );

      expect(device.observation, 'Obs inicial');
    });
  });

  group('DeviceCustomer.copyWith', () {
    test('departureDate: null limpa a data de saída', () {
      final device = DeviceCustomer.fromJson(
        _json()..['departureDate'] = '2026-12-01T00:00:00',
      );
      expect(device.departureDate, isNotNull);

      final kept = device.copyWith(problem: 'Novo');
      expect(kept.departureDate, DateTime(2026, 12, 1));

      final cleared = device.copyWith(departureDate: null);
      expect(cleared.departureDate, isNull);
    });
  });

  group('DeviceCustomer.computedBudgetFeeCollected', () {
    test('70.10 + 0.10 quita a taxa de 70.20', () {
      final paid = DeviceCustomer.fromJson(
        _json()
          ..['budgetFee'] = 70.20
          ..['payments'] = const [
            {
              'paymentId': 1,
              'paymentDate': '2026-01-01T00:00:00',
              'paymentType': 'pix',
              'paymentValue': 70.10,
              'category': 'taxa_orcamento',
            },
            {
              'paymentId': 2,
              'paymentDate': '2026-01-02T00:00:00',
              'paymentType': 'pix',
              'paymentValue': 0.10,
              'category': 'taxa_orcamento',
            },
          ],
      );

      expect(paid.totalPaidFee, const Money.fromCents(7020));
      expect(paid.computedBudgetFeeCollected, isTrue);

      final underpaid = DeviceCustomer.fromJson(
        _json()
          ..['budgetFee'] = 70.20
          ..['payments'] = const [
            {
              'paymentId': 1,
              'paymentDate': '2026-01-01T00:00:00',
              'paymentType': 'pix',
              'paymentValue': 70.19,
              'category': 'taxa_orcamento',
            },
          ],
      );
      expect(underpaid.computedBudgetFeeCollected, isFalse);
    });
  });
}
