import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/widgets/customer_list_card.dart';

import '../../../../support/fixtures/customer_fixture.dart';
import '../../../../support/widget_test_harness.dart';

Widget _card(MinifiedCustomerModel customer, {VoidCallback? onTap}) {
  return Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: CustomerListCard(customer: customer, onTap: onTap ?? () {}),
    ),
  );
}

void main() {
  testWidgets('cliente sem aparelho mostra "Sem aparelhos" e nenhuma OS', (
    tester,
  ) async {
    var tapped = false;

    await pumpAppWidget(
      tester,
      _card(makeMinifiedCustomer(customerId: 7), onTap: () => tapped = true),
    );

    expect(find.bySemanticsIdentifier('customersList.card.7'), findsOneWidget);
    expect(find.text('Sem aparelhos'), findsOneWidget);
    expect(find.textContaining('OS aberta'), findsNothing);
    expect(find.textContaining('Última visita'), findsNothing);

    await tester.tap(find.bySemanticsIdentifier('customersList.card.7'));
    expect(tapped, isTrue);
  });

  testWidgets('cliente com aparelhos e sem OS aberta mostra só os aparelhos', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _card(
        makeMinifiedCustomer(
          customerId: 8,
          devicesCount: 2,
          openOrdersCount: 0,
        ),
      ),
    );

    expect(find.text('2 aparelhos'), findsOneWidget);
    expect(find.textContaining('OS aberta'), findsNothing);
    expect(find.textContaining('Última visita'), findsNothing);
  });

  testWidgets('cliente com OS aberta mostra OS em azul e a última visita', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _card(
        makeMinifiedCustomer(
          customerId: 9,
          devicesCount: 1,
          openOrdersCount: 2,
          lastVisitDate: DateTime(2026, 11, 20),
        ),
      ),
    );

    expect(find.text('1 aparelho'), findsOneWidget);
    expect(find.text('2 OS abertas'), findsOneWidget);
    expect(find.text('Última visita: 20/11/2026'), findsOneWidget);

    final openOrders = tester.widget<Text>(find.text('2 OS abertas'));
    expect(openOrders.style?.color, WsColors.primary);
  });

  testWidgets('não exibe a observação do cliente no card da listagem (D-15)', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _card(makeMinifiedCustomer(customerId: 11, notes: 'Só retira à tarde')),
    );

    expect(find.textContaining('Só retira à tarde'), findsNothing);
  });

  testWidgets('nome e ID usam os papéis de texto do DS (WORKS-55)', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _card(makeMinifiedCustomer(customerId: 12, name: 'maria silva')),
    );

    final name = tester.widget<Text>(find.text('Maria Silva'));
    expect(name.style, WsTextStyles.cardTitle);

    final id = tester.widget<Text>(find.text('ID #12'));
    expect(
      id.style,
      WsTextStyles.badge.copyWith(color: WsColors.textSecondary),
    );
  });

  for (final scale in const [1.0, 1.25]) {
    testWidgets('card completo sem overflow na escala $scale em 390px', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        _card(
          makeMinifiedCustomer(
            customerId: 13,
            name: 'Maria Aparecida da Silva Oliveira',
            email: 'maria.oliveira@exemplo.com.br',
            devicesCount: 3,
            openOrdersCount: 2,
            lastVisitDate: DateTime(2026, 11, 20),
          ),
        ),
        surfaceSize: const Size(390, 844),
        textScaler: TextScaler.linear(scale),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('customersList.card.13'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
