import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_header_and_device_card.dart';

import '../../../../support/fixtures/service_order_fixture.dart';
import '../../../../support/widget_test_harness.dart';

Widget _card(OrderDetailsViewData data) {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: OrderHeaderAndDeviceCard(
          data: data,
          onToggleUrgency: () {},
          onTapRevision: () {},
          onSelectStatus: (_) {},
          onEditPhysicalDevice: () {},
          onEditAccessories: () {},
          onTapOriginOrder: (_) {},
          onTapCustomer: () {},
        ),
      ),
    ),
  );
}

ServiceOrder _orderWithNotes(String? notes) {
  return buildServiceOrder(
    customer: ServiceOrderCustomer(
      id: 10,
      name: 'Maria Silva',
      cpf: '52998224725',
      notes: notes,
      phones: const [
        ServiceOrderCustomerPhone(id: 1, number: '11999990000', main: true),
      ],
    ),
  );
}

void main() {
  testWidgets('mostra a observação do cliente junto ao nome na OS (D-14)', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1080));

    final data = orderDetailsViewDataFrom(_orderWithNotes('Só retira à tarde'));

    await tester.pumpWidget(_card(data));
    await tester.pumpAndSettle();

    expect(data.customerNotes, 'Só retira à tarde');
    expect(
      find.bySemanticsIdentifier('orderDetails.customerNotes'),
      findsOneWidget,
    );
    expect(find.textContaining('Só retira à tarde'), findsOneWidget);
  });

  testWidgets('omite a observação quando ela é nula ou vazia', (tester) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1080));

    await tester.pumpWidget(
      _card(orderDetailsViewDataFrom(_orderWithNotes(null))),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsIdentifier('orderDetails.customerNotes'),
      findsNothing,
    );

    await tester.pumpWidget(
      _card(orderDetailsViewDataFrom(_orderWithNotes('   '))),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsIdentifier('orderDetails.customerNotes'),
      findsNothing,
    );
  });

  testWidgets('mostra o chip de acessório com a inicial maiúscula', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1080));

    final data = orderDetailsViewDataFrom(
      buildServiceOrder(
        accessories: const [ServiceOrderAccessory(id: 7, name: 'cabo')],
      ),
    );

    await tester.pumpWidget(_card(data));
    await tester.pumpAndSettle();

    expect(find.text('Cabo'), findsOneWidget);
    expect(find.text('cabo'), findsNothing);
    // Só a exibição muda: o valor salvo continua como cadastrado.
    expect(data.accessories, ['cabo']);
  });
}
