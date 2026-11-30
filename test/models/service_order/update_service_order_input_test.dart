import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/service_order/update_service_order_input.dart';

void main() {
  group('UpdateServiceOrderInput (F11)', () {
    test('serializes only provided editable fields', () {
      const input = UpdateServiceOrderInput(
        problem: 'Tela trincada',
        serviceValue: Money.fromCents(25000),
        warrantyDays: 90,
      );

      final json = input.toJson();

      expect(json, {
        'problem': 'Tela trincada',
        'serviceValue': 250.0,
        'warrantyDays': 90,
      });
      expect(json.containsKey('customerName'), isFalse);
      expect(json.containsKey('brandName'), isFalse);
      expect(json.containsKey('technicianName'), isFalse);
      expect(json.containsKey('departureDate'), isFalse);
    });
  });
}
