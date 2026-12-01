import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/search/order_search_token.dart';

void main() {
  ParsedOrderSearchToken parse(String raw) => ParsedOrderSearchToken.parse(raw);

  group('ParsedOrderSearchToken.parse', () {
    test('termo vazio não classifica nada', () {
      expect(parse('   ').kind, OrderSearchTokenKind.none);
    });

    test('AP + número é o aparelho', () {
      for (final raw in ['AP-12', 'ap12', 'ap 12', ' AP-0012 ']) {
        final token = parse(raw);
        expect(token.kind, OrderSearchTokenKind.physicalDevice, reason: raw);
        expect(token.numericId, 12, reason: raw);
        expect(token.normalizedLabel, 'AP-0012', reason: raw);
      }
    });

    test('OS/# + número ou até 7 dígitos é a OS', () {
      for (final raw in ['OS-12', 'os12', 'os 12', '#12', '12', '0012']) {
        final token = parse(raw);
        expect(token.kind, OrderSearchTokenKind.serviceOrder, reason: raw);
        expect(token.numericId, 12, reason: raw);
        expect(token.normalizedLabel, 'OS-0012', reason: raw);
      }
      expect(parse('9999999').kind, OrderSearchTokenKind.serviceOrder);
    });

    test('8 a 10 dígitos é telefone', () {
      expect(parse('8765-4321').kind, OrderSearchTokenKind.phone);
      expect(parse('98765-4321').kind, OrderSearchTokenKind.phone);
      final whole = parse('(11) 3333-4444');
      expect(whole.kind, OrderSearchTokenKind.phone);
      expect(whole.normalizedLabel, '(11) 3333-4444');
    });

    test('11 dígitos é telefone ou CPF', () {
      for (final raw in ['11987654321', '(11) 98765-4321', '317.814.770-51']) {
        expect(parse(raw).kind, OrderSearchTokenKind.phoneOrCpf, reason: raw);
      }
    });

    test('CNPJ válido, numérico ou alfanumérico', () {
      expect(parse('11.222.333/0001-81').kind, OrderSearchTokenKind.cnpj);
      final alpha = parse('12abc34501de35');
      expect(alpha.kind, OrderSearchTokenKind.cnpj);
      expect(alpha.normalizedLabel, '12.ABC.345/01DE-35');
    });

    test('o resto é texto livre', () {
      for (final raw in [
        'Rita',
        'samsung celular',
        'SN-LOTEF-001',
        'g24',
        'rita 0003',
        '551198765432',
        '11.222.333/0001-80',
      ]) {
        final token = parse(raw);
        expect(token.kind, OrderSearchTokenKind.general, reason: raw);
        expect(token.normalizedLabel, raw, reason: raw);
      }
    });
  });
}
