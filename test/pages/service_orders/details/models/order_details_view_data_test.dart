import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';

import '../../../../support/fixtures/service_order_fixture.dart';

// Saída às 08:00 com garantia de 30 dias: o último dia válido é 2026-04-09.
final _departure = DateTime(2026, 3, 10, 8);

DeviceOrderHistoryItem _history({DateTime? departure, int? warrantyDays}) =>
    DeviceOrderHistoryItem(
      orderId: 1,
      status: StatusEnum.delivered,
      isRevision: false,
      hasUrgency: false,
      problem: 'Não liga',
      diagnosis: '',
      technicianName: 'Carlos',
      entryDate: DateTime(2026, 3, 1, 9),
      departureDate: departure,
      serviceValue: Money.zero,
      warrantyDays: warrantyDays,
    );

OrderDetailsViewData _view({DateTime? departure, int? warrantyDays}) =>
    orderDetailsViewDataFrom(
      buildServiceOrder(
        id: 1001,
        status: StatusEnum.delivered,
        departureDate: departure,
        warrantyDays: warrantyDays,
      ),
    );

void _warrantyGroup(
  String name,
  bool Function({DateTime? departure, int? warrantyDays, required DateTime now})
  withinAt,
) {
  group(name, () {
    final validNow = <(String, DateTime)>[
      ('no último dia às 07:59', DateTime(2026, 4, 9, 7, 59)),
      ('no último dia às 09:00', DateTime(2026, 4, 9, 9)),
      ('no último dia às 23:59:59', DateTime(2026, 4, 9, 23, 59, 59)),
    ];
    for (final (label, now) in validNow) {
      test('$label → válida', () {
        expect(
          withinAt(departure: _departure, warrantyDays: 30, now: now),
          isTrue,
        );
      });
    }

    test('no dia seguinte às 00:00 → expirada', () {
      expect(
        withinAt(
          departure: _departure,
          warrantyDays: 30,
          now: DateTime(2026, 4, 10),
        ),
        isFalse,
      );
    });

    test('sem data de saída → não está em garantia', () {
      expect(
        withinAt(
          departure: null,
          warrantyDays: 30,
          now: DateTime(2026, 4, 9, 9),
        ),
        isFalse,
      );
    });

    test('sem dias de garantia → não está em garantia', () {
      expect(
        withinAt(
          departure: _departure,
          warrantyDays: null,
          now: DateTime(2026, 4, 9, 9),
        ),
        isFalse,
      );
    });

    test('zero dias de garantia → não está em garantia', () {
      expect(
        withinAt(
          departure: _departure,
          warrantyDays: 0,
          now: DateTime(2026, 3, 10, 9),
        ),
        isFalse,
      );
    });
  });
}

ServiceOrderHistoryItem _historyItem(
  String field, {
  String? oldValue,
  String? newValue,
  required DateTime date,
}) => ServiceOrderHistoryItem(
  field: field,
  oldValue: oldValue,
  newValue: newValue,
  date: date,
);

StatusEnum? _previousStatusFromHistory(List<ServiceOrderHistoryItem> history) =>
    orderDetailsViewDataFrom(
      buildServiceOrder(status: StatusEnum.delivered, history: history),
    ).previousStatusBeforeClose;

void _previousStatusGroup() {
  group('_previousStatus (previousStatusBeforeClose)', () {
    test('DESC history with multiple transitions (Novo → Em andamento → Pronto → Entregue) → ready', () {
      final history = [
        _historyItem(
          'status',
          oldValue: 'PRONTO',
          newValue: 'ENTREGUE',
          date: DateTime(2026, 3, 4),
        ),
        _historyItem(
          'status',
          oldValue: 'EM_ANDAMENTO',
          newValue: 'PRONTO',
          date: DateTime(2026, 3, 3),
        ),
        _historyItem(
          'status',
          oldValue: 'NOVO',
          newValue: 'EM_ANDAMENTO',
          date: DateTime(2026, 3, 2),
        ),
        _historyItem('status', newValue: 'NOVO', date: DateTime(2026, 3, 1)),
      ];

      expect(_previousStatusFromHistory(history), StatusEnum.ready);
    });

    test('DESC history closing to Descartado with non-status entries interleaved → notApproved', () {
      final history = [
        _historyItem(
          'status',
          oldValue: 'NAO_APROVADO',
          newValue: 'DESCARTADO',
          date: DateTime(2026, 3, 6),
        ),
        _historyItem(
          'observation',
          oldValue: 'Antigo',
          newValue: 'Atual',
          date: DateTime(2026, 3, 5, 12),
        ),
        _historyItem(
          'serviceValue',
          oldValue: '10000',
          newValue: '15000',
          date: DateTime(2026, 3, 5, 10),
        ),
        _historyItem(
          'status',
          oldValue: 'AGUARDANDO',
          newValue: 'NAO_APROVADO',
          date: DateTime(2026, 3, 4),
        ),
        _historyItem(
          'status',
          oldValue: 'NOVO',
          newValue: 'AGUARDANDO',
          date: DateTime(2026, 3, 2),
        ),
        _historyItem('status', newValue: 'NOVO', date: DateTime(2026, 3, 1)),
      ];

      expect(_previousStatusFromHistory(history), StatusEnum.notApproved);
    });

    test('DESC history with close → undo → close again → most recent closing oldValue (inProgress)', () {
      final history = [
        _historyItem(
          'status',
          oldValue: 'EM_ANDAMENTO',
          newValue: 'ENTREGUE',
          date: DateTime(2026, 3, 6),
        ),
        _historyItem(
          'status',
          oldValue: 'ENTREGUE',
          newValue: 'EM_ANDAMENTO',
          date: DateTime(2026, 3, 5),
        ),
        _historyItem(
          'status',
          oldValue: 'PRONTO',
          newValue: 'ENTREGUE',
          date: DateTime(2026, 3, 4),
        ),
        _historyItem(
          'status',
          oldValue: 'NOVO',
          newValue: 'PRONTO',
          date: DateTime(2026, 3, 2),
        ),
        _historyItem('status', newValue: 'NOVO', date: DateTime(2026, 3, 1)),
      ];

      expect(_previousStatusFromHistory(history), StatusEnum.inProgress);
    });

    test(
      'history without any closing transition (Novo → Em andamento) → null',
      () {
        final history = [
          _historyItem(
            'status',
            oldValue: 'NOVO',
            newValue: 'EM_ANDAMENTO',
            date: DateTime(2026, 3, 2),
          ),
          _historyItem('status', newValue: 'NOVO', date: DateTime(2026, 3, 1)),
        ];

        expect(_previousStatusFromHistory(history), isNull);
      },
    );
  });
}

void main() {
  _previousStatusGroup();
  _warrantyGroup(
    'DeviceOrderHistoryItem.isWithinWarrantyAt',
    ({departure, warrantyDays, required now}) => _history(
      departure: departure,
      warrantyDays: warrantyDays,
    ).isWithinWarrantyAt(now),
  );
  _warrantyGroup(
    'OrderDetailsViewData.isWithinWarrantyAt',
    ({departure, warrantyDays, required now}) => _view(
      departure: departure,
      warrantyDays: warrantyDays,
    ).isWithinWarrantyAt(now),
  );
}
