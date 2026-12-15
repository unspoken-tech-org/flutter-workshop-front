import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_quick_filters_bar.dart';

import '../../../../support/widget_test_harness.dart';

Future<void> _pump(
  WidgetTester tester, {
  bool compact = false,
  VoidCallback? onToggleOnlyOpen,
}) async {
  configureDesktopTestViewport(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: WsTheme.light(),
      home: Scaffold(
        body: OrdersListQuickFiltersBar(
          onlyOpenActive: false,
          onlyUrgencyActive: false,
          onlyRevisionActive: false,
          onToggleOnlyOpen: onToggleOnlyOpen ?? () {},
          onToggleUrgency: () {},
          onToggleRevision: () {},
          compact: compact,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('padrão mantém o rótulo "Apenas OS abertas"', (tester) async {
    await _pump(tester);

    expect(find.text('Apenas OS abertas'), findsOneWidget);
    expect(find.text('Abertas'), findsNothing);
  });

  testWidgets('compact usa "Abertas" e mantém as três pílulas em uma linha', (
    tester,
  ) async {
    await _pump(tester, compact: true);

    expect(find.text('Abertas'), findsOneWidget);
    expect(find.text('Apenas OS abertas'), findsNothing);
    expect(find.text('Urgentes'), findsOneWidget);
    expect(find.text('Em revisão'), findsOneWidget);

    final openTop = tester.getTopLeft(
      find.bySemanticsIdentifier('ordersList.quick.onlyOpen'),
    );
    final revisionTop = tester.getTopLeft(
      find.bySemanticsIdentifier('ordersList.quick.revision'),
    );
    expect(revisionTop.dy, openTop.dy);
  });

  testWidgets('compact continua chamando onToggleOnlyOpen ao tocar', (
    tester,
  ) async {
    var toggles = 0;
    await _pump(tester, compact: true, onToggleOnlyOpen: () => toggles++);

    await tester.tap(find.bySemanticsIdentifier('ordersList.quick.onlyOpen'));

    expect(toggles, 1);
  });

  testWidgets('não mostra contagem e usa violeta no ponto de Em revisão', (
    tester,
  ) async {
    await _pump(tester);

    for (final label in ['Apenas OS abertas', 'Urgentes', 'Em revisão']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.textContaining(RegExp(r'\(\d+\)')), findsNothing);

    final revision = find.bySemanticsIdentifier('ordersList.quick.revision');
    final dot = tester.widget<Container>(
      find.descendant(of: revision, matching: find.byType(Container)).first,
    );
    final decoration = dot.decoration! as BoxDecoration;
    expect(decoration.color, WsColors.violet);
  });
}
