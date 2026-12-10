import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_detail_shimmer.dart';
import 'package:flutter_workshop_front/widgets/shimmer_container.dart';

import '../../../../support/widget_test_harness.dart';

/// Mesma moldura da página de detalhe: 20 px da página e 16 px do contêiner.
Widget _page() => Scaffold(
  body: SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: const CustomerDetailShimmer(),
    ),
  ),
);

void main() {
  group('CustomerDetailShimmer', () {
    for (final width in [360.0, 411.0]) {
      for (final scale in [1.0, 1.25]) {
        testWidgets(
          'não estoura em ${width.toInt()} px com escala de fonte $scale',
          (tester) async {
            await pumpAppWidget(
              tester,
              _page(),
              surfaceSize: Size(width, 800),
              textScaler: TextScaler.linear(scale),
            );
            // O shimmer anima sem parar: pump simples, nunca pumpAndSettle.
            await tester.pump();

            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('mantém as duas barras do cabeçalho no desktop', (
      tester,
    ) async {
      await pumpAppWidget(tester, _page());
      await tester.pump();

      final bars = find.byType(ShimmerContainer);
      expect(tester.getSize(bars.at(0)), const Size(180, 24));
      expect(tester.getSize(bars.at(1)), const Size(160, 48));
    });
  });
}
