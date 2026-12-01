import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/cpf_cnpj_formatter.dart';

/// Applies [input] over [previous] as the formatter receives it from the
/// engine (typing at the end), returning the resulting text.
String _type(TextInputFormatter formatter, String input, {String? previous}) {
  final oldValue = TextEditingValue(
    text: previous ?? '',
    selection: TextSelection.collapsed(offset: (previous ?? '').length),
  );
  return formatter
      .formatEditUpdate(oldValue, TextEditingValue(text: input))
      .text;
}

void main() {
  final formatter = CpfCnpjFormatter();

  group('CpfCnpjFormatter máscara de CPF', () {
    test('formata até 11 dígitos como CPF', () {
      expect(_type(formatter, '529'), '529');
      expect(_type(formatter, '529982'), '529.982');
      expect(_type(formatter, '529982247'), '529.982.247');
      expect(_type(formatter, '52998224725'), '529.982.247-25');
    });

    test('reaproveita a máscara já digitada sem duplicar separadores', () {
      expect(_type(formatter, '529.982.247-25'), '529.982.247-25');
    });
  });

  group('CpfCnpjFormatter máscara de CNPJ', () {
    test('troca para a máscara de CNPJ a partir do 12º caractere', () {
      expect(_type(formatter, '11222333000'), '112.223.330-00');
      expect(_type(formatter, '112223330001'), '11.222.333/0001');
      expect(_type(formatter, '11222333000181'), '11.222.333/0001-81');
    });

    test('usa a máscara de CNPJ assim que aparece uma letra', () {
      expect(_type(formatter, '12A'), '12.A');
      expect(_type(formatter, '12ABC34501DE35'), '12.ABC.345/01DE-35');
    });

    test('passa letras para maiúsculas', () {
      expect(_type(formatter, '12abc34501de35'), '12.ABC.345/01DE-35');
    });
  });

  group('CpfCnpjFormatter limites', () {
    test('descarta a digitação além de 14 caracteres normalizados', () {
      const previous = '12.ABC.345/01DE-35';

      expect(_type(formatter, '${previous}9', previous: previous), previous);
    });

    test('apagar deixa o valor vazio', () {
      expect(_type(formatter, '', previous: '529.982.247-25'), '');
      expect(
        _type(formatter, '529.982.247-2', previous: '529.982.247-25'),
        '529.982.247-2',
      );
    });

    test('colapsa a seleção no fim do texto formatado', () {
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '11222333000181'),
      );

      expect(result.text, '11.222.333/0001-81');
      expect(
        result.selection,
        const TextSelection.collapsed(offset: '11.222.333/0001-81'.length),
      );
    });
  });
}
