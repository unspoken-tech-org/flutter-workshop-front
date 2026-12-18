import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_header_and_device_card.dart';

import '../../../../support/fixtures/service_order_fixture.dart';
import '../../../../support/widget_test_harness.dart';

Widget _card(
  OrderDetailsViewData data, {
  ValueChanged<CustomerPhones>? onWhatsApp,
  TextScaler? textScaler,
}) {
  return MaterialApp(
    builder: textScaler == null
        ? null
        : (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          ),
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
          onTapWhatsApp: onWhatsApp,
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

  testWidgets(
    'mostra wa.me no principal e expande os secundários pela pílula +N',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1080));

      final tapped = <CustomerPhones>[];
      final data = orderDetailsViewDataFrom(
        buildServiceOrder(
          customer: const ServiceOrderCustomer(
            id: 10,
            name: 'Maria Silva',
            phones: [
              ServiceOrderCustomerPhone(
                id: 1,
                number: '11999990000',
                main: true,
              ),
              ServiceOrderCustomerPhone(
                id: 2,
                number: '1133334444',
                main: false,
                name: 'Trabalho',
              ),
            ],
          ),
        ),
      );

      await tester.pumpWidget(_card(data, onWhatsApp: tapped.add));
      await tester.pumpAndSettle();

      expect(find.text('(11) 99999-0000'), findsOneWidget);
      expect(find.text('Principal'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
      // Secundários ficam recolhidos até tocar na pílula "+N".
      expect(find.text('Trabalho: (11) 3333-4444'), findsNothing);
      expect(
        find.bySemanticsIdentifier('orderDetails.whatsapp.2'),
        findsNothing,
      );

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.phones.toggle'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Trabalho: (11) 3333-4444'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('orderDetails.whatsapp.1'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.whatsapp.2'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsIdentifier('orderDetails.whatsapp.2'));
      await tester.pumpAndSettle();

      expect(tapped, hasLength(1));
      expect(tapped.single.id, 2);
      expect(tapped.single.name, 'Trabalho');
    },
  );

  testWidgets('rótulos do cabeçalho usam os papéis de texto do DS (WORKS-55)', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1080));

    await tester.pumpWidget(
      _card(orderDetailsViewDataFrom(_orderWithNotes('Só retira à tarde'))),
    );
    await tester.pumpAndSettle();

    final accessories = tester.widget<Text>(find.text('Acessórios:'));
    expect(
      accessories.style,
      WsTextStyles.fieldLabel.copyWith(color: WsColors.textSecondary),
    );

    final none = tester.widget<Text>(find.text('Nenhum'));
    expect(
      none.style,
      WsTextStyles.caption.copyWith(
        fontStyle: FontStyle.italic,
        color: WsColors.textMuted,
      ),
    );
  });

  testWidgets('OrderDeviceIdentity mostra Tensão na ordem e no layout certo', (
    tester,
  ) async {
    final data = orderDetailsViewDataFrom(
      buildServiceOrder(
        customerDevice: const ServiceOrderCustomerDevice(
          id: 501,
          code: 'AP-501',
          type: 'Televisor',
          brand: 'Samsung',
          model: 'UN50',
          colors: ['Preto'],
          label: 'Sala',
          serialNumber: 'SN-1',
          physicalNotes: 'Ok',
          voltage: DeviceVoltage.v127,
        ),
      ),
    );
    expect(data.physicalDevice.voltage, DeviceVoltage.v127);

    configureDesktopTestViewport(tester, size: const Size(1440, 1080));
    await tester.pumpWidget(_card(data));
    await tester.pumpAndSettle();

    final ident = find.text('Identificação: Sala', findRichText: true);
    final serial = find.text('Série: SN-1', findRichText: true);
    final voltage = find.text('Tensão: 127V', findRichText: true);
    final notes = find.text('Obs. físicas: Ok', findRichText: true);
    expect(ident, findsOneWidget);
    expect(serial, findsOneWidget);
    expect(voltage, findsOneWidget);
    expect(notes, findsOneWidget);
    expect(tester.getTopLeft(ident).dx, lessThan(tester.getTopLeft(serial).dx));
    expect(
      tester.getTopLeft(serial).dx,
      lessThan(tester.getTopLeft(voltage).dx),
    );
    expect(
      tester.getTopLeft(voltage).dx,
      lessThan(tester.getTopLeft(notes).dx),
    );

    // Mobile: uma informação por linha, na mesma ordem.
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(ident).dy, lessThan(tester.getTopLeft(serial).dy));
    expect(
      tester.getTopLeft(serial).dy,
      lessThan(tester.getTopLeft(voltage).dy),
    );
    expect(
      tester.getTopLeft(voltage).dy,
      lessThan(tester.getTopLeft(notes).dy),
    );
  });

  testWidgets('OrderDeviceIdentity sem tensão mostra «Não informado»', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1080));
    final data = orderDetailsViewDataFrom(buildServiceOrder());

    await tester.pumpWidget(_card(data));
    await tester.pumpAndSettle();

    expect(
      find.text('Tensão: Não informado', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('OrderDeviceIdentity cabe em 360 px com fonte 2.0', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(360, 640));
    final data = orderDetailsViewDataFrom(
      buildServiceOrder(
        customerDevice: const ServiceOrderCustomerDevice(
          id: 501,
          code: 'AP-501',
          type: 'Televisor',
          brand: 'Samsung',
          model: 'UN50',
          colors: ['Preto'],
          label: 'Sala principal',
          serialNumber: 'SN-SERIE-GRANDE-123',
          physicalNotes: 'Pequenos riscos na moldura inferior direita',
          voltage: DeviceVoltage.batteryDc,
        ),
      ),
    );

    await tester.pumpWidget(
      _card(data, textScaler: const TextScaler.linear(2.0)),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Tensão: Bateria/DC', findRichText: true), findsOneWidget);
  });

  testWidgets('mostra a pílula "Origem: OS-XXXX" e abre a OS de origem', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1080));

    final tapped = <int>[];
    final data = orderDetailsViewDataFrom(
      buildServiceOrder(id: 6, originOrderId: 842),
    );

    await tester.pumpWidget(
      MaterialApp(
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
              onTapOriginOrder: tapped.add,
              onTapCustomer: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Origem: OS-0842'), findsOneWidget);
    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.originOrderLink'),
    );
    await tester.pumpAndSettle();
    expect(tapped, [842]);
  });

  testWidgets('OS encerrada desabilita urgência e reclassificar revisão', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1080));

    final data = orderDetailsViewDataFrom(
      buildServiceOrder(
        id: 6,
        status: StatusEnum.delivered,
        urgency: true,
        revision: true,
      ),
    );

    await tester.pumpWidget(_card(data));
    await tester.pumpAndSettle();

    final urgencyInk = tester.widget<InkWell>(
      find.descendant(
        of: find.bySemanticsIdentifier('orderDetails.urgency'),
        matching: find.byType(InkWell),
      ),
    );
    expect(urgencyInk.onTap, isNull);

    final revisionInk = tester.widget<InkWell>(
      find.descendant(
        of: find.bySemanticsIdentifier('orderDetails.revision'),
        matching: find.byType(InkWell),
      ),
    );
    expect(revisionInk.onTap, isNull);
    expect(
      find.bySemanticsIdentifier('orderDetails.statusLocked'),
      findsOneWidget,
    );
  });

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    for (final scale in const [1.0, 1.25]) {
      testWidgets('cabeçalho completo sem overflow em ${size.width.round()}px '
          'com escala $scale', (tester) async {
        configureDesktopTestViewport(tester, size: size);

        final data = orderDetailsViewDataFrom(
          buildServiceOrder(
            customer: const ServiceOrderCustomer(
              id: 10,
              name: 'Maria Aparecida da Silva Oliveira',
              notes: 'Só retira à tarde',
              phones: [
                ServiceOrderCustomerPhone(
                  id: 1,
                  number: '11999990000',
                  main: true,
                ),
              ],
            ),
            accessories: const [
              ServiceOrderAccessory(id: 7, name: 'cabo'),
              ServiceOrderAccessory(id: 8, name: 'fonte'),
              ServiceOrderAccessory(id: 9, name: 'manual'),
              ServiceOrderAccessory(id: 10, name: 'cartão'),
            ],
          ),
        );

        await tester.pumpWidget(
          _card(data, textScaler: TextScaler.linear(scale)),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('orderDetails.customerLink'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.customerNotes'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
