import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';

void main() {
  group('ServiceOrderQuery.alert', () {
    test('envia alert= somente quando o filtro está ativo', () {
      expect(
        const ServiceOrderQuery().toQueryParameters(),
        isNot(contains('alert')),
      );
      expect(
        const ServiceOrderQuery(
          alert: ServiceOrderAlert.readyAwaitingPickup,
        ).toQueryParameters()['alert'],
        'READY_AWAITING_PICKUP',
      );
      expect(
        const ServiceOrderQuery(
          alert: ServiceOrderAlert.withoutContact,
        ).toQueryParameters()['alert'],
        'WITHOUT_CONTACT',
      );
    });

    test('copyWith preserva e limpa o filtro de alerta', () {
      const query = ServiceOrderQuery(alert: ServiceOrderAlert.withoutContact);

      expect(query.copyWith(page: 1).alert, ServiceOrderAlert.withoutContact);
      expect(query.copyWith(clearAlert: true).alert, isNull);
    });
  });

  group('ServiceOrderQuery.departureDates', () {
    test(
      'serializa initialDepartureDate e finalDepartureDate em YYYY-MM-DD',
      () {
        final query = ServiceOrderQuery(
          initialDepartureDate: DateTime(2026, 11, 10),
          finalDepartureDate: DateTime(2026, 12, 10),
        );

        final params = query.toQueryParameters();
        expect(params['initialDepartureDate'], '2026-11-10');
        expect(params['finalDepartureDate'], '2026-12-10');
        expect(
          const ServiceOrderQuery().toQueryParameters(),
          isNot(contains('initialDepartureDate')),
        );
        expect(
          const ServiceOrderQuery().toQueryParameters(),
          isNot(contains('finalDepartureDate')),
        );
      },
    );

    test('copyWith preserva e limpa as datas de saída', () {
      final query = ServiceOrderQuery(
        initialDepartureDate: DateTime(2026, 11, 10),
        finalDepartureDate: DateTime(2026, 12, 10),
      );

      final kept = query.copyWith(page: 1);
      expect(kept.initialDepartureDate, DateTime(2026, 11, 10));
      expect(kept.finalDepartureDate, DateTime(2026, 12, 10));

      final cleared = query.copyWith(
        clearInitialDepartureDate: true,
        clearFinalDepartureDate: true,
      );
      expect(cleared.initialDepartureDate, isNull);
      expect(cleared.finalDepartureDate, isNull);
    });

    test('igualdade e hashCode consideram todos os filtros', () {
      final a = ServiceOrderQuery(
        status: const [StatusEnum.delivered],
        initialDepartureDate: DateTime(2026, 11, 10),
        finalDepartureDate: DateTime(2026, 12, 10),
      );
      final b = a.copyWith(page: 0);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(
        a,
        isNot(equals(a.copyWith(initialDepartureDate: DateTime(2026, 11, 9)))),
      );
    });
  });

  group('ServiceOrderAlert.tryParse', () {
    test('aceita o valor canônico em qualquer caixa', () {
      expect(
        ServiceOrderAlert.tryParse('ready_awaiting_pickup'),
        ServiceOrderAlert.readyAwaitingPickup,
      );
      expect(
        ServiceOrderAlert.tryParse(' WITHOUT_CONTACT '),
        ServiceOrderAlert.withoutContact,
      );
      expect(
        ServiceOrderAlert.tryParse('needs_attention'),
        ServiceOrderAlert.needsAttention,
      );
    });
    test('needsAttention envia alert=NEEDS_ATTENTION', () {
      expect(
        const ServiceOrderQuery(
          alert: ServiceOrderAlert.needsAttention,
        ).toQueryParameters()['alert'],
        'NEEDS_ATTENTION',
      );
    });

    test('devolve null para ausente ou desconhecido', () {
      expect(ServiceOrderAlert.tryParse(null), isNull);
      expect(ServiceOrderAlert.tryParse('  '), isNull);
      expect(ServiceOrderAlert.tryParse('OTHER'), isNull);
    });
  });
}
