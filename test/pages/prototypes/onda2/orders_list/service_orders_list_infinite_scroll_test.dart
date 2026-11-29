import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_mock_data.dart';
import 'package:flutter_workshop_front/main_prototypes.dart';
import 'package:intl/date_symbol_data_local.dart';

Finder _bySemanticsIdentifier(String identifier) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is Semantics && widget.properties.identifier == identifier,
  );
}

Future<void> _openOrdersList(WidgetTester tester) async {
  await tester.pumpWidget(const Onda2PrototypesApp());
  await tester.pumpAndSettle();
  final hubCard = _bySemanticsIdentifier('proto.hub.ordersList');
  await tester.ensureVisible(hubCard);
  await tester.tap(hubCard);
  await tester.pumpAndSettle();
}

Future<void> _scrollToEnd(WidgetTester tester) async {
  final scrollable = find
      .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
      .first;
  final state = tester.state<ScrollableState>(scrollable);
  state.position.jumpTo(state.position.maxScrollExtent);
  await tester.pump();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  testWidgets('loads the OS list page by page until the end', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final total = buildServiceOrdersListPagedMock().length;

    await _openOrdersList(tester);

    expect(find.text('OS encontradas: $total de $total'), findsOneWidget);
    expect(_bySemanticsIdentifier('proto.ordersList.endOfList'), findsNothing);

    await _scrollToEnd(tester);
    expect(
      _bySemanticsIdentifier('proto.ordersList.loadingMore'),
      findsOneWidget,
    );

    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 700));
      if (_bySemanticsIdentifier(
        'proto.ordersList.endOfList',
      ).evaluate().isNotEmpty) {
        break;
      }
      await _scrollToEnd(tester);
    }

    expect(
      _bySemanticsIdentifier('proto.ordersList.endOfList'),
      findsOneWidget,
    );
    expect(find.text('Fim da lista · $total OS'), findsOneWidget);
    expect(
      _bySemanticsIdentifier('proto.ordersList.loadingMore'),
      findsNothing,
    );
  });

  testWidgets('a new search goes back to the first page', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await _openOrdersList(tester);

    await _scrollToEnd(tester);
    await tester.pump(const Duration(milliseconds: 700));

    await tester.enterText(find.byType(TextField).first, 'OS-1423');
    await tester.pumpAndSettle();

    expect(find.text('OS encontradas: 1 de 60'), findsOneWidget);
    expect(
      _bySemanticsIdentifier('proto.ordersList.card.1423'),
      findsOneWidget,
    );
    expect(find.text('Fim da lista · 1 OS'), findsOneWidget);
  });
}
