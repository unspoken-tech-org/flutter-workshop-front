import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_payments_card.dart';

import '../../../../support/fixtures/device_customer_fixture.dart';
import '../../../../support/widget_test_harness.dart';

void main() {
  testWidgets('linha do tempo usa o ícone e o rótulo curto compartilhados', (
    tester,
  ) async {
    final deviceCustomer = makeDeviceCustomer(
      serviceValue: const Money.fromCents(15000),
      payments: [
        makeCustomerDevicePayment(
          paymentType: PaymentType.pix,
          category: PaymentCategory.budgetFee,
          value: const Money.fromCents(5000),
        ),
      ],
    );

    await pumpAppWidget(
      tester,
      Scaffold(
        body: Center(
          child: SizedBox(
            width: 380,
            child: OrderPaymentsCard(
              deviceCustomer: deviceCustomer,
              onAddPayment: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Círculo da linha do tempo e pílula do tipo usam o mesmo ícone.
    expect(find.byIcon(Icons.pix), findsNWidgets(2));
    expect(find.text('Taxa de orçamento'), findsOneWidget);
    expect(find.text('Pix'), findsOneWidget);
    expect(find.text('Recebido por Carlos Eduardo Oliveira'), findsOneWidget);
  });
}
