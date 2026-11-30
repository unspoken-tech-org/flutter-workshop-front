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
}

NewOrderLookupMatch _match(int id, String name) {
  return NewOrderLookupMatch(
    customer: NewOrderCustomer(id: id, name: name, phone: '(11) 90000-0000'),
  );
}

class _CustomerStepHost extends StatefulWidget {
  const _CustomerStepHost({super.key});

  @override
  State<_CustomerStepHost> createState() => _CustomerStepHostState();
}

class _CustomerStepHostState extends State<_CustomerStepHost> {
  List<NewOrderLookupMatch> _matches = [_match(8, 'Cliente Oito')];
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
