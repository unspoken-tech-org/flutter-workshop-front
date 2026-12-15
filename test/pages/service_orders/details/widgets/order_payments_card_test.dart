import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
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
    expect(find.byIcon(Icons.pix), findsOneWidget);
    expect(find.text('Taxa de orçamento'), findsOneWidget);
    expect(find.text('Pix'), findsOneWidget);
    expect(find.text('Recebido por Carlos Eduardo Oliveira'), findsOneWidget);
  });

  testWidgets('título, rótulos e pílulas usam os papéis do DS (WORKS-55)', (
    tester,
  ) async {
    final deviceCustomer = makeDeviceCustomer(
      serviceValue: const Money.fromCents(15000),
      payments: [makeCustomerDevicePayment(paymentType: PaymentType.pix)],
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
      surfaceSize: const Size(1280, 800),
    );
    await tester.pumpAndSettle();

    final title = tester.widget<Text>(find.text('Pagamentos'));
    expect(title.style, WsTextStyles.headlineMd);

    final sectionLabel = tester.widget<Text>(find.text('HISTÓRICO'));
    expect(
      sectionLabel.style,
      WsTextStyles.labelMd.copyWith(
        letterSpacing: 0.6,
        color: WsColors.textMuted,
      ),
    );

    final type = tester.widget<Text>(find.text('Pix'));
    expect(type.style?.fontFamily, WsFonts.mono);
    expect(type.style?.fontSize, greaterThanOrEqualTo(13));
    expect(type.style?.fontWeight, FontWeight.w600);
  });

  for (final scale in const [1.0, 1.25]) {
    testWidgets('card completo sem overflow na escala $scale em 390px', (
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
          makeCustomerDevicePayment(
            paymentType: PaymentType.credito,
            value: const Money.fromCents(10000),
          ),
        ],
      );

      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: OrderPaymentsCard(
              deviceCustomer: deviceCustomer,
              onAddPayment: (_) {},
            ),
          ),
        ),
        surfaceSize: const Size(390, 844),
        textScaler: TextScaler.linear(scale),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('orderDetails.addPayment'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
