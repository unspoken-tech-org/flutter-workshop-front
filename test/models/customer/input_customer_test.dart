import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer/input_customer.dart';

void main() {
  group('InputCustomer.toJson', () {
    test('sends gender for a person (CPF)', () {
      const customer = InputCustomer(
        name: 'Maria',
        cpf: '52998224725',
        gender: 'Feminino',
        phones: [],
      );

      expect(customer.toJson()['gender'], 'Feminino');
    });

    test('omits gender when it is null or empty (CNPJ)', () {
      const cleared = InputCustomer(
        name: 'Empresa Numero CNPJ',
        cpf: '11222333000181',
        phones: [],
      );
      final empty = cleared.copyWith(gender: '');

      expect(cleared.toJson().containsKey('gender'), isFalse);
      expect(empty.toJson().containsKey('gender'), isFalse);
      expect(cleared.toJson()['cpf'], '11222333000181');
    });
  });

  group('InputCustomer.copyWith', () {
    test('clears gender when null is passed and keeps it when omitted', () {
      const customer = InputCustomer(gender: 'Masculino');

      expect(customer.copyWith().gender, 'Masculino');
      expect(customer.copyWith(gender: null).gender, isNull);
      expect(customer.copyWith(name: 'Ana').gender, 'Masculino');
    });

    test('clears notes when null is passed and keeps it when omitted', () {
      const customer = InputCustomer(notes: 'Prefere WhatsApp');

      expect(customer.copyWith().notes, 'Prefere WhatsApp');
      expect(customer.copyWith(notes: null).notes, isNull);
      expect(customer.copyWith(name: 'Ana').notes, 'Prefere WhatsApp');
    });
  });

  group('InputCustomer notes', () {
    test('serializes the observation trimmed', () {
      const customer = InputCustomer(notes: '  Só retira à tarde  ');

      expect(customer.toJson()['notes'], 'Só retira à tarde');
    });

    test('sends null when the observation is empty or only spaces', () {
      expect(
        const InputCustomer(notes: '').toJson()['notes'],
        isNull,
        reason: 'o PUT precisa limpar a observação ao salvar em branco',
      );
      expect(const InputCustomer(notes: '   ').toJson()['notes'], isNull);
      expect(const InputCustomer().toJson()['notes'], isNull);
    });
  });
}
