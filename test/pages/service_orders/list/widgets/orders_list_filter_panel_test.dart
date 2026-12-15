import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_filter_panel.dart';

import '../../../../support/widget_test_harness.dart';

void main() {
  group('SelectedFiltersStrip', () {
    testWidgets('exibe chip removível do filtro de alerta ativo', (
      tester,
    ) async {
      var removed = 0;
      await pumpAppWidget(
        tester,
        Scaffold(
          backgroundColor: WsColors.surface,
          body: SelectedFiltersStrip(
            state: const OrdersListFilterState(
              alert: ServiceOrderAlert.readyAwaitingPickup,
            ),
            onRemoveType: (_) {},
            onRemoveBrand: (_) {},
            onRemoveStatus: (_) {},
            onRemoveAlert: () => removed++,
            onRemoveOnlyOpen: () {},
            onRemoveUrgency: () {},
            onRemoveRevision: () {},
            onClearDates: () {},
            onClearDepartureDates: () {},
            onClearAll: () {},
          ),
        ),
      );

      expect(find.text('Alerta: Prontos sem retirada'), findsOneWidget);
      final chip = find.bySemanticsIdentifier('ordersList.alertFilterChip');
      expect(chip, findsOneWidget);

      await tester.tap(
        find.bySemanticsIdentifier('ordersList.alertFilterChip.remove'),
      );
      await tester.pump();

      expect(removed, 1);
    });

    testWidgets('mantém o alerta fora da contagem de filtros avançados', (
      tester,
    ) async {
      const state = OrdersListFilterState(
        alert: ServiceOrderAlert.withoutContact,
      );

      expect(state.filtersApplied, 0);
    });

    test('período de encerramento conta como filtro ativo', () {
      final state = OrdersListFilterState(
        initialDepartureDate: DateTime(2026, 11, 10),
        finalDepartureDate: DateTime(2026, 12, 10),
      );

      expect(state.hasActiveFilters, isTrue);
      expect(state.filtersApplied, 1);
    });

    testWidgets('exibe chip removível do período de encerramento', (
      tester,
    ) async {
      var removed = 0;
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SelectedFiltersStrip(
            state: OrdersListFilterState(
              initialDepartureDate: DateTime(2026, 11, 10),
              finalDepartureDate: DateTime(2026, 12, 10),
            ),
            onRemoveType: (_) {},
            onRemoveBrand: (_) {},
            onRemoveStatus: (_) {},
            onRemoveAlert: () {},
            onRemoveOnlyOpen: () {},
            onRemoveUrgency: () {},
            onRemoveRevision: () {},
            onClearDates: () {},
            onClearDepartureDates: () => removed++,
            onClearAll: () {},
          ),
        ),
      );

      expect(
        find.text('Encerramento: 10/11/2026 – 10/12/2026'),
        findsOneWidget,
      );
      await tester.tap(
        find.bySemanticsIdentifier(
          'ordersList.activeFilter.departureDate.remove',
        ),
      );
      await tester.pump();
      expect(removed, 1);
    });

    testWidgets('cada filtro ativo tem uma etiqueta removível', (tester) async {
      final removed = <String>[];
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SelectedFiltersStrip(
            state: const OrdersListFilterState(
              onlyUrgency: true,
              onlyRevision: true,
              selectedStatuses: {StatusEnum.ready},
            ),
            onRemoveType: (value) => removed.add('type:$value'),
            onRemoveBrand: (value) => removed.add('brand:$value'),
            onRemoveStatus: (value) => removed.add('status:${value.dbName}'),
            onRemoveAlert: () => removed.add('alert'),
            onRemoveOnlyOpen: () => removed.add('onlyOpen'),
            onRemoveUrgency: () => removed.add('urgency'),
            onRemoveRevision: () => removed.add('revision'),
            onClearDates: () => removed.add('dates'),
            onClearDepartureDates: () => removed.add('departure'),
            onClearAll: () => removed.add('all'),
          ),
        ),
      );

      expect(find.text('Urgentes'), findsOneWidget);
      expect(find.text('Em revisão'), findsOneWidget);
      expect(find.text('Status: Pronto'), findsOneWidget);

      await tester.tap(
        find.bySemanticsIdentifier('ordersList.activeFilter.urgency.remove'),
      );
      await tester.pump();
      expect(removed, ['urgency']);

      await tester.tap(
        find.bySemanticsIdentifier('ordersList.activeFilter.revision.remove'),
      );
      await tester.pump();
      expect(removed, ['urgency', 'revision']);

      await tester.tap(
        find.bySemanticsIdentifier(
          'ordersList.activeFilter.status.PRONTO.remove',
        ),
      );
      await tester.pump();
      expect(removed, ['urgency', 'revision', 'status:PRONTO']);
    });

    testWidgets('o preset "Apenas OS abertas" vira uma única etiqueta', (
      tester,
    ) async {
      var removedOnlyOpen = 0;
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SelectedFiltersStrip(
            state: OrdersListFilterState(
              onlyOpen: true,
              selectedStatuses: {...OrdersListFilterState.openStatuses},
            ),
            onRemoveType: (_) {},
            onRemoveBrand: (_) {},
            onRemoveStatus: (_) {},
            onRemoveAlert: () {},
            onRemoveOnlyOpen: () => removedOnlyOpen++,
            onRemoveUrgency: () {},
            onRemoveRevision: () {},
            onClearDates: () {},
            onClearDepartureDates: () {},
            onClearAll: () {},
          ),
        ),
      );

      expect(find.text('Apenas OS abertas'), findsOneWidget);
      expect(find.textContaining('Status:'), findsNothing);

      await tester.tap(
        find.bySemanticsIdentifier('ordersList.activeFilter.onlyOpen.remove'),
      );
      await tester.pump();
      expect(removedOnlyOpen, 1);
    });

    testWidgets('"Limpar" chama onClearAll', (tester) async {
      var cleared = 0;
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SelectedFiltersStrip(
            state: const OrdersListFilterState(
              onlyUrgency: true,
              selectedTypes: {'Notebook'},
              selectedBrands: {'Dell'},
            ),
            onRemoveType: (_) {},
            onRemoveBrand: (_) {},
            onRemoveStatus: (_) {},
            onRemoveAlert: () {},
            onRemoveOnlyOpen: () {},
            onRemoveUrgency: () {},
            onRemoveRevision: () {},
            onClearDates: () {},
            onClearDepartureDates: () {},
            onClearAll: () => cleared++,
          ),
        ),
      );

      expect(find.text('Tipo: Notebook'), findsOneWidget);
      expect(find.text('Marca: Dell'), findsOneWidget);
      expect(find.text('Urgentes'), findsOneWidget);

      await tester.tap(find.bySemanticsIdentifier('ordersList.strip.clearAll'));
      await tester.pump();
      expect(cleared, 1);
    });
  });
}
