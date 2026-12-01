import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/customer_step_section.dart';

import '../../../../support/widget_test_harness.dart';

void main() {
  testWidgets(
    'o identifier do card acompanha o cliente quando os resultados mudam',
    (tester) async {
      configureDesktopTestViewport(tester);
      final hostKey = GlobalKey<_CustomerStepHostState>();

      await tester.pumpWidget(_CustomerStepHost(key: hostKey));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.customerCard.8'),
        findsOneWidget,
      );
      expect(find.text('Cliente Oito'), findsOneWidget);
      final previousCard = tester.element(
        find.bySemanticsIdentifier('newOrder.customerCard.8'),
      );

      hostKey.currentState!.replaceMatches([_match(9, 'Cliente Nove')]);
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.customerCard.9'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('newOrder.customerCard.8'),
        findsNothing,
      );
      expect(find.text('Cliente Nove'), findsOneWidget);
      expect(find.text('Cliente Oito'), findsNothing);
      expect(
        identical(
          previousCard,
          tester.element(find.bySemanticsIdentifier('newOrder.customerCard.9')),
        ),
        isFalse,
        reason:
            'o card precisa ser recriado para o nó de semântica não reutilizar '
            'o identifier do cliente anterior',
      );
    },
  );

  testWidgets('mostra a observação do cliente no card do passo 1 (D-14)', (
    tester,
  ) async {
    configureDesktopTestViewport(tester);

    await tester.pumpWidget(
      _CustomerStepHost(
        initialMatches: [_match(8, 'Cliente Oito', notes: 'Só retira à tarde')],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Obs.: Só retira à tarde'), findsOneWidget);
  });

  testWidgets('não mostra observação quando o cliente não tem uma', (
    tester,
  ) async {
    configureDesktopTestViewport(tester);

    await tester.pumpWidget(
      _CustomerStepHost(initialMatches: [_match(8, 'Cliente Oito')]),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Obs.:'), findsNothing);
  });

  testWidgets('cadastro rápido limita a observação a 500 caracteres', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 2400));

    await tester.pumpWidget(const _QuickRegisterHost());
    await tester.pumpAndSettle();

    final notesField = find.descendant(
      of: find.bySemanticsIdentifier('newOrder.quickCustomerNotes'),
      matching: find.byType(EditableText),
    );
    expect(notesField, findsOneWidget);

    await tester.enterText(notesField, 'a' * 520);
    await tester.pump();

    final field = tester.widget<TextFormField>(
      find.descendant(
        of: find.bySemanticsIdentifier('newOrder.quickCustomerNotes'),
        matching: find.byType(TextFormField),
      ),
    );
    expect(field.controller!.text.length, 500);
    expect(find.text('500/500'), findsOneWidget);
  });
}

NewOrderLookupMatch _match(int id, String name, {String? notes}) {
  return NewOrderLookupMatch(
    customer: NewOrderCustomer(
      id: id,
      name: name,
      phone: '(11) 90000-0000',
      notes: notes,
    ),
  );
}

class _QuickRegisterHost extends StatelessWidget {
  const _QuickRegisterHost();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CustomerStepSection(
            matches: const [],
            onQueryChanged: (_) {},
            selectedCustomer: null,
            isQuickRegister: true,
            onSelectCustomer: (customer, {matchedDevice}) {},
            onToggleQuickRegister: (_) {},
            onCreateQuickCustomer: (_) {},
          ),
        ),
      ),
    );
  }
}

class _CustomerStepHost extends StatefulWidget {
  const _CustomerStepHost({super.key, this.initialMatches});

  final List<NewOrderLookupMatch>? initialMatches;

  @override
  State<_CustomerStepHost> createState() => _CustomerStepHostState();
}

class _CustomerStepHostState extends State<_CustomerStepHost> {
  late List<NewOrderLookupMatch> _matches =
      widget.initialMatches ?? [_match(8, 'Cliente Oito')];
  NewOrderCustomer? _selectedCustomer;

  void replaceMatches(List<NewOrderLookupMatch> matches) {
    setState(() => _matches = matches);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: CustomerStepSection(
          matches: _matches,
          onQueryChanged: (_) {},
          selectedCustomer: _selectedCustomer,
          isQuickRegister: false,
          onSelectCustomer: (customer, {matchedDevice}) {
            setState(() => _selectedCustomer = customer);
          },
          onToggleQuickRegister: (_) {},
          onCreateQuickCustomer: (_) {},
        ),
      ),
    );
  }
}
