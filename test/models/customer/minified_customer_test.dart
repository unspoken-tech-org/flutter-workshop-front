import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';

void main() {
  group('MinifiedCustomerModel.fromJson', () {
    test('reads the D-15 activity fields', () {
      final customer = MinifiedCustomerModel.fromJson({
        'id': 5,
        'name': 'Maria Silva',
        'createdAt': '2026-01-01T10:00:00',
        'cpf': '52998224725',
        'mainPhone': '11999999999',
        'email': 'maria@example.com',
        'gender': 'F',
        'devicesCount': 3,
        'openOrdersCount': 2,
        'lastVisitDate': '2026-11-20T14:30:00',
      });

      expect(customer.devicesCount, 3);
      expect(customer.openOrdersCount, 2);
      expect(customer.lastVisitDate, DateTime(2026, 11, 20, 14, 30));
    });

    test('defaults activity fields when the payload is the old one', () {
      final customer = MinifiedCustomerModel.fromJson({
        'id': 5,
        'name': 'Maria Silva',
        'createdAt': '2026-01-01T10:00:00',
        'cpf': '52998224725',
        'mainPhone': '11999999999',
        'email': null,
        'gender': 'F',
      });

      expect(customer.devicesCount, 0);
      expect(customer.openOrdersCount, 0);
      expect(customer.lastVisitDate, isNull);
    });

    test('treats a null or empty gender as no gender', () {
      final base = {
        'id': 5,
        'name': 'Empresa Numero CNPJ',
        'createdAt': '2026-01-01T10:00:00',
        'cpf': '11222333000181',
      };

      expect(
        MinifiedCustomerModel.fromJson({...base, 'gender': null}).gender,
        '',
      );
      expect(
        MinifiedCustomerModel.fromJson({...base, 'gender': ''}).gender,
        '',
      );
    });

    test('keeps an explicit null lastVisitDate', () {
      final customer = MinifiedCustomerModel.fromJson({
        'id': 5,
        'name': 'Maria Silva',
        'createdAt': '2026-01-01T10:00:00',
        'cpf': '52998224725',
        'gender': 'F',
        'devicesCount': 1,
        'openOrdersCount': 0,
        'lastVisitDate': null,
      });

      expect(customer.devicesCount, 1);
      expect(customer.lastVisitDate, isNull);
    });

    test('reads notes and defaults to null when absent', () {
      final base = {
        'id': 5,
        'name': 'Maria Silva',
        'createdAt': '2026-01-01T10:00:00',
        'cpf': '52998224725',
        'gender': 'F',
      };

      expect(
        MinifiedCustomerModel.fromJson({
          ...base,
          'notes': 'Só retira à tarde',
        }).notes,
        'Só retira à tarde',
      );
      expect(MinifiedCustomerModel.fromJson(base).notes, isNull);
    });
  });
}
