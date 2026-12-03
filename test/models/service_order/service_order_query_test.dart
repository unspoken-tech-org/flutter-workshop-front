import 'package:flutter_test/flutter_test.dart';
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
    });

    test('devolve null para ausente ou desconhecido', () {
      expect(ServiceOrderAlert.tryParse(null), isNull);
      expect(ServiceOrderAlert.tryParse('  '), isNull);
      expect(ServiceOrderAlert.tryParse('OTHER'), isNull);
    });
  });
}
