import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';

import '../../support/widget_test_harness.dart';

void main() {
  group('OrderStatusStripeCard value visibility', () {
    testWidgets('oculta valor quando value é null ou Money.zero', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: Column(
            children: [
              OrderStatusStripeCard(
                semanticsId: 'card.null',
                orderNumber: 1,
                status: StatusEnum.newDevice,
                problem: 'Tela trincada após queda',
                entryDate: DateTime(2026, 12, 6, 15, 50),
                value: null,
              ),
              OrderStatusStripeCard(
                semanticsId: 'card.zero',
                orderNumber: 2,
                status: StatusEnum.newDevice,
                problem: 'Não liga',
                entryDate: DateTime(2026, 12, 6, 16, 0),
                value: Money.zero,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('R\$'), findsNothing);
    });

    testWidgets('exibe valor formatado quando value é positivo', (
      tester,
    ) async {
      final value = Money.fromReais(250);
      await pumpAppWidget(
        tester,
        Scaffold(
          body: OrderStatusStripeCard(
            semanticsId: 'card.positive',
            orderNumber: 3,
            status: StatusEnum.inProgress,
            problem: 'Troca de tela',
            entryDate: DateTime(2026, 12, 6, 16, 30),
            value: value,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(value.toBrCurrency), findsOneWidget);
    });
  });

  group('OrderStatusCompactCard value visibility', () {
    testWidgets('oculta valor quando value é null ou Money.zero', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: Column(
            children: [
              OrderStatusCompactCard(
                semanticsId: 'compact.null',
                orderNumber: 1,
                status: StatusEnum.newDevice,
                problem: 'Tela trincada',
                entryDate: DateTime(2026, 12, 6, 15, 50),
              ),
              OrderStatusCompactCard(
                semanticsId: 'compact.zero',
                orderNumber: 2,
                status: StatusEnum.newDevice,
                problem: 'Não liga',
                entryDate: DateTime(2026, 12, 6, 16, 0),
                value: Money.zero,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('R\$'), findsNothing);
    });

    testWidgets('exibe valor formatado quando value é positivo', (
      tester,
    ) async {
      final value = Money.fromReais(180);
      await pumpAppWidget(
        tester,
        Scaffold(
          body: OrderStatusCompactCard(
            semanticsId: 'compact.positive',
            orderNumber: 3,
            status: StatusEnum.ready,
            problem: 'Troca de bateria',
            entryDate: DateTime(2026, 12, 6, 16, 30),
            value: value,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(value.toBrCurrency), findsOneWidget);
    });
  });
}
