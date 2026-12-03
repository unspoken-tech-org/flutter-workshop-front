import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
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
            onClearDates: () {},
            onClearAll: () {},
          ),
        ),
      );

      expect(find.text('Alerta: Prontos sem retirada'), findsOneWidget);
      final chip = find.bySemanticsIdentifier('ordersList.alertFilterChip');
      expect(chip, findsOneWidget);

      await tester.tap(find.byIcon(Icons.cancel));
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
  });
}
