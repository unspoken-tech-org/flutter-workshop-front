import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';

void main() {
  group('BrFormat.date', () {
    test('formata e lê dd/MM/yyyy', () {
      expect(BrFormat.date(DateTime(2026, 3, 5)), '05/03/2026');
      expect(BrFormat.parseDate('05/03/2026'), DateTime(2026, 3, 5));
    });

    test('tryParseDate rejeita datas impossíveis e texto livre', () {
      expect(BrFormat.tryParseDate('31/02/2026'), isNull);
      expect(BrFormat.tryParseDate('abc'), isNull);
      expect(BrFormat.tryParseDate('28/02/2026'), DateTime(2026, 2, 28));
    });
  });

  group('BrFormat.digitsOnly', () {
    test('mantém só os dígitos', () {
      expect(BrFormat.digitsOnly('(11) 91234-5678'), '11912345678');
      expect(BrFormat.digitsOnly(null), '');
    });
  });

  group('BrFormat.phone', () {
    test('formata 11 e 10 dígitos', () {
      expect(BrFormat.phone('11912345678'), '(11) 91234-5678');
      expect(BrFormat.phone('1132345678'), '(11) 3234-5678');
    });

    test('devolve o texto original quando não cabe no formato', () {
      expect(BrFormat.phone('12345'), '12345');
      expect(BrFormat.phone(null), '');
    });
  });

  group('BrFormat.normalizeDocument', () {
    test('remove a máscara e passa para maiúsculas', () {
      expect(BrFormat.normalizeDocument('529.982.247-25'), '52998224725');
      expect(
        BrFormat.normalizeDocument('12.abc.345/01de-35'),
        '12ABC34501DE35',
      );
      expect(BrFormat.normalizeDocument(null), '');
    });
  });

  group('BrFormat.document', () {
    test('formata CPF com ou sem máscara', () {
      expect(BrFormat.document('52998224725'), '529.982.247-25');
      expect(BrFormat.document('529.982.247-25'), '529.982.247-25');
    });

    test('formata CNPJ numérico e alfanumérico', () {
      expect(BrFormat.document('11222333000181'), '11.222.333/0001-81');
      expect(BrFormat.document('12ABC34501DE35'), '12.ABC.345/01DE-35');
      expect(BrFormat.document('12.abc.345/01de-35'), '12.ABC.345/01DE-35');
    });

    test('devolve o texto original fora do padrão e vazio para null', () {
      expect(BrFormat.document('123'), '123');
      expect(BrFormat.document('12ABC34501DE3A'), '12ABC34501DE3A');
      expect(BrFormat.document(null), '');
    });
  });
}
