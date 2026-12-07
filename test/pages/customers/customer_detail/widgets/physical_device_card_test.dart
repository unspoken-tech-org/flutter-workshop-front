import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/physical_device_card.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';

import '../../../../support/widget_test_harness.dart';

CustomerDeviceSummary _device({
  CustomerDeviceOrderSummary? lastOrder,
  bool withinWarranty = true,
}) {
  return CustomerDeviceSummary(
    id: 1,
    code: 'AP-0001',
    customerId: 7,
    typeId: 1,
    typeName: 'Notebook',
    brandId: 1,
    brandName: 'Dell',
    modelId: 1,
    modelName: 'Inspiron 15',
    colors: const [CustomerDeviceColor(id: 1, name: 'Preto')],
    label: 'Do escritório',
    serialNumber: 'SN-123456',
    physicalNotes: 'Tampa riscada',
    orderCount: 2,
    lastOrder: lastOrder,
    warrantyUntil: withinWarranty ? DateTime(2026, 12, 1) : null,
    inWarranty: withinWarranty,
    disposed: false,
    hasOpenOrder: false,
    duplicateCandidateIds: const [],
  );
}

CustomerDeviceOrderSummary _lastOrder() {
  return CustomerDeviceOrderSummary(
    id: 42,
    status: StatusEnum.delivered,
    entryDate: DateTime(2026, 11, 20),
    departureDate: DateTime(2026, 11, 25),
    problem: 'Não liga',
    budgetFee: Money.zero,
    serviceValue: const Money.fromCents(12000),
    revision: false,
    urgency: false,
  );
}

Widget _card(CustomerDeviceSummary device) {
  return Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: PhysicalDeviceCard(
        device: device,
        isExpanded: false,
        onToggleExpand: () {},
        onAddSimilar: () {},
      ),
    ),
  );
}

void main() {
  testWidgets('título e metadados usam os papéis de texto do DS (WORKS-55)', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _card(_device()),
      surfaceSize: const Size(1280, 800),
    );

    final title = tester.widget<Text>(
      find.text('Notebook Dell Inspiron 15 (Preto)'),
    );
    expect(title.style, WsTextStyles.cardTitle);

    final label = tester.widget<Text>(
      find.text('Identificação: Do escritório'),
    );
    expect(
      label.style,
      WsTextStyles.fieldLabel.copyWith(color: WsColors.textPrimary),
    );

    final serial = tester.widget<Text>(find.text('Nº de série: SN-123456'));
    expect(
      serial.style,
      WsTextStyles.bodySmall.copyWith(color: WsColors.textPrimary),
    );

    final notes = tester.widget<Text>(find.text('Tampa riscada'));
    expect(
      notes.style,
      WsTextStyles.bodySmall.copyWith(color: WsColors.textSecondary),
    );
  });

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    for (final scale in const [1.0, 1.25]) {
      testWidgets('sem overflow em ${size.width.round()}px com escala $scale', (
        tester,
      ) async {
        await pumpAppWidget(
          tester,
          _card(_device(lastOrder: _lastOrder(), withinWarranty: false)),
          surfaceSize: size,
          textScaler: TextScaler.linear(scale),
        );
        await tester.pumpAndSettle();

        expect(find.text('Notebook Dell Inspiron 15 (Preto)'), findsOneWidget);
        expect(find.text('Na oficina'), findsNothing);
        expect(find.text('2 OS'), findsNothing);
        // "Última OS" fica fora do card compacto, abaixo das informações do aparelho.
        expect(find.text('Última OS'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(OrderStatusCompactCard),
            matching: find.text('Última OS'),
          ),
          findsNothing,
        );
        final compactCard = tester.widget<Card>(
          find.descendant(
            of: find.byType(OrderStatusCompactCard),
            matching: find.byType(Card),
          ),
        );
        expect(compactCard.clipBehavior, Clip.antiAlias);
        // O rodapé do card só oferece o clone do aparelho; a Nova OS fica no
        // cabeçalho da seção "Aparelhos do Cliente".
        expect(find.text('Nova OS'), findsNothing);
        expect(find.text('Clonar Aparelho'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier(
            'customerDetail.device.AP-0001.addSimilar',
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('customerDetail.device.AP-0001.newOrder'),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
