import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/utils/customer_gender_util.dart';

void main() {
  group('customerGenderLabel', () {
    test('traduz os valores gravados pelo cadastro', () {
      expect(customerGenderLabel('Masculino'), 'Masculino');
      expect(customerGenderLabel('Feminino'), 'Feminino');
      expect(customerGenderLabel('Outro'), 'Outro');
    });

    test(
      'traduz os valores legados da base (MALE/FEMALE/OTHER e iniciais)',
      () {
        expect(customerGenderLabel('MALE'), 'Masculino');
        expect(customerGenderLabel('FEMALE'), 'Feminino');
        expect(customerGenderLabel('OTHER'), 'Outro');
        expect(customerGenderLabel('M'), 'Masculino');
        expect(customerGenderLabel('F'), 'Feminino');
        expect(customerGenderLabel('O'), 'Outro');
      },
    );

    test('ignora caixa e espaços ao redor', () {
      expect(customerGenderLabel('  feminino '), 'Feminino');
      expect(customerGenderLabel('female'), 'Feminino');
    });

    test('devolve null quando não há sexo (CNPJ, vazio ou desconhecido)', () {
      expect(customerGenderLabel(''), isNull);
      expect(customerGenderLabel('   '), isNull);
      expect(customerGenderLabel('X'), isNull);
    });
  });
}
