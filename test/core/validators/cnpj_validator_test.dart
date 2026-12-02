import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/validators/cnpj_validator.dart';

void main() {
  group('CnpjValidator.isValid', () {
    test('aceita CNPJ numérico com e sem máscara', () {
      expect(CnpjValidator.isValid('11222333000181'), isTrue);
      expect(CnpjValidator.isValid('11.222.333/0001-81'), isTrue);
    });

    test('aceita CNPJ alfanumérico com e sem máscara, em qualquer caixa', () {
      expect(CnpjValidator.isValid('12ABC34501DE35'), isTrue);
      expect(CnpjValidator.isValid('12.ABC.345/01DE-35'), isTrue);
      expect(CnpjValidator.isValid('12abc34501de35'), isTrue);
    });

    test('rejeita dígito verificador errado, letra no DV e tamanho errado', () {
      for (final invalid in [
        '11222333000182',
        '12ABC34501DE36',
        '12ABC34501DE3A',
        '1122233300018',
        '112223330001811',
        '1122233300018A',
      ]) {
        expect(
          CnpjValidator.isValid(invalid),
          isFalse,
          reason: '$invalid não é CNPJ',
        );
      }
    });

    test('rejeita documento com todos os caracteres iguais', () {
      expect(CnpjValidator.isValid('00000000000000'), isFalse);
      expect(CnpjValidator.isValid('AAAAAAAAAAAAAA'), isFalse);
    });

    test('rejeita CPF, texto vazio e lixo', () {
      expect(CnpjValidator.isValid('52998224725'), isFalse);
      expect(CnpjValidator.isValid(''), isFalse);
      expect(CnpjValidator.isValid('documento'), isFalse);
    });
  });
}
