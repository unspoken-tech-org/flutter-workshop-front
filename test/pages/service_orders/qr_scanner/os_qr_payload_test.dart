import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/os_qr_payload.dart';

void main() {
  group('OsQrPayload.parse', () {
    test('aceita workshop://os/{id} com id positivo', () {
      expect(OsQrPayload.parse('workshop://os/123'), 123);
      expect(OsQrPayload.parse('workshop://os/1'), 1);
    });

    test('ignora espaços nas pontas', () {
      expect(OsQrPayload.parse('  workshop://os/42\n'), 42);
    });

    test('encode gera o formato que parse aceita', () {
      expect(OsQrPayload.parse(OsQrPayload.encode(1234)), 1234);
    });

    for (final raw in [
      null,
      '',
      'https://os/123',
      'workshop:/os/123',
      'Workshop://os/123',
      'workshop://order/123',
      'workshop://OS/123',
      'workshop://os/',
      'workshop://os/abc',
      'workshop://os/12a',
      'workshop://os/1.5',
      'workshop://os/0',
      'workshop://os/000',
      'workshop://os/-5',
      'workshop://os/+5',
      'workshop://os/123/fotos',
      'workshop://os/123?x=1',
      'workshop://os/123#a',
      'workshop://os/ 123',
      'workshop://os/1234567890',
      'xworkshop://os/123',
      'workshop://os/123 lixo',
      '123',
    ]) {
      test('rejeita ${raw == null ? 'null' : '"$raw"'}', () {
        expect(OsQrPayload.parse(raw), isNull);
      });
    }
  });

  group('OsQrPayload.parseOrderNumber', () {
    test('aceita só dígitos positivos', () {
      expect(OsQrPayload.parseOrderNumber('1234'), 1234);
      expect(OsQrPayload.parseOrderNumber(' 7 '), 7);
    });

    for (final raw in [null, '', '0', '-1', '12a', '1 2', '1234567890']) {
      test('rejeita ${raw == null ? 'null' : '"$raw"'}', () {
        expect(OsQrPayload.parseOrderNumber(raw), isNull);
      });
    }
  });
}
