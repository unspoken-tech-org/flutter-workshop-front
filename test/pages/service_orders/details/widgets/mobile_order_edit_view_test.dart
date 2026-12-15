import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/mobile_order_edit_view.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_operational_sections.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';
import 'package:provider/provider.dart';

import '../../../../support/fixtures/service_order_fixture.dart';
import '../../../../support/widget_test_harness.dart';

Future<void> _pumpEditView(
  WidgetTester tester, {
  required OrderDetailsViewData data,
  required VoidCallback onCancel,
  required OrderSaveCallback onSave,
  List<String> technicians = const ['Carlos'],
}) async {
  configureDesktopTestViewport(tester, size: const Size(390, 844));
  final scrollController = ScrollController();
  addTearDown(scrollController.dispose);
  await tester.pumpWidget(
    Provider<OrderDetailsCatalog>.value(
      value: OrderDetailsCatalog(technicians: technicians),
      child: MaterialApp(
        theme: WsTheme.light(disablePageTransitions: true),
        home: Scaffold(
          body: MobileOrderEditView(
            data: data,
            scrollController: scrollController,
            onCancelEditing: onCancel,
            onSave: onSave,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

OrderDetailsViewData _data({
  bool revision = false,
  bool feeCollected = false,
  String technicianName = 'Carlos',
}) {
  final order = buildServiceOrder(
    id: 6,
    status: StatusEnum.ready,
    revision: revision,
    problem: 'Teclado com teclas falhando',
    budget: 'Troca do teclado ABNT2',
    observation: 'Retorno de revisão',
    budgetFee: revision ? Money.zero : const Money.fromCents(5000),
    serviceValue: revision ? Money.zero : const Money.fromCents(28000),
    warrantyDays: 90,
    entryDate: DateTime(2026, 12, 1, 9),
    technician: ServiceOrderTechnician(id: 1, name: technicianName),
    payments: feeCollected
        ? [
            ServiceOrderPayment(
              id: 1,
              paymentDate: DateTime(2026, 12, 1, 10),
              paymentType: 'PIX',
              paymentValue: const Money.fromCents(5000),
              category: 'taxa_orcamento',
              receivedBy: 'Carlos',
            ),
          ]
        : const [],
    customerDevice: const ServiceOrderCustomerDevice(
      id: 6,
      code: 'AP-006',
      type: 'Notebook',
      brand: 'Lenovo',
      model: 'ThinkPad T14',
      colors: ['Preto'],
    ),
    customer: const ServiceOrderCustomer(
      id: 10,
      name: 'Ana Beatriz Silva',
      phones: [],
    ),
  );
  return orderDetailsViewDataFrom(order, now: DateTime(2026, 12, 15));
}

Finder _fieldIn(String identifier) => find.descendant(
  of: find.bySemanticsIdentifier(identifier),
  matching: find.byType(TextField),
);

void main() {
  testWidgets('campo de texto sobe ao topo com o rótulo à vista', (
    tester,
  ) async {
    await _pumpEditView(
      tester,
      data: _data(),
      onCancel: () {},
      onSave:
          ({
            required problem,
            required budget,
            required observation,
            required warrantyDays,
            required budgetFee,
            required serviceValue,
            required technicianName,
            required entryDate,
          }) {},
    );
    addTearDown(tester.view.resetViewInsets);
    final top = tester.getTopLeft(find.byType(KeyboardRevealScrollView)).dy;

    await tester.tap(_fieldIn('orderDetails.budget'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    final label = find.text('Diagnóstico / Orçamento técnico');
    expect(tester.getTopLeft(label).dy - top, inInclusiveRange(0, 12));
  });

  testWidgets(
    'renderiza cabeçalho, faixa de contexto e os 4 cards operacionais',
    (tester) async {
      await _pumpEditView(
        tester,
        data: _data(),
        onCancel: () {},
        onSave:
            ({
              required problem,
              required budget,
              required observation,
              required warrantyDays,
              required budgetFee,
              required serviceValue,
              required technicianName,
              required entryDate,
            }) {},
      );

      expect(
        find.textContaining('Editar OS-0006', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.text('Ana Beatriz Silva · Notebook Lenovo ThinkPad T14'),
        findsOneWidget,
      );
      expect(
        find.text('Altere os campos desejados e toque em Salvar alterações.'),
        findsOneWidget,
      );
      for (final title in const [
        'Diagnóstico',
        'Datas e garantia',
        'Valores',
        'Responsável e notas',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      await tester.ensureVisible(
        find.bySemanticsIdentifier('orderDetails.technician'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Carlos'), findsWidgets);
      expect(
        find.bySemanticsIdentifier('orderDetails.cancelEdit'),
        findsOneWidget,
      );
      expect(find.bySemanticsIdentifier('orderDetails.save'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Salvar alterações'), findsOneWidget);
    },
  );

  testWidgets('botões × e Cancelar disparam a mesma ação de cancelamento', (
    tester,
  ) async {
    var cancels = 0;
    await _pumpEditView(
      tester,
      data: _data(),
      onCancel: () => cancels++,
      onSave:
          ({
            required problem,
            required budget,
            required observation,
            required warrantyDays,
            required budgetFee,
            required serviceValue,
            required technicianName,
            required entryDate,
          }) {},
    );

    await tester.tap(find.byTooltip('Cancelar edição'));
    await tester.pumpAndSettle();
    expect(cancels, 1);

    await tester.tap(find.bySemanticsIdentifier('orderDetails.cancelEdit'));
    await tester.pumpAndSettle();
    expect(cancels, 2);
  });

  testWidgets(
    'salvar envia campos alterados e omite valores e data iguais aos originais',
    (tester) async {
      final saved = <Map<String, Object?>>[];
      await _pumpEditView(
        tester,
        data: _data(),
        onCancel: () {},
        onSave:
            ({
              required problem,
              required budget,
              required observation,
              required warrantyDays,
              required budgetFee,
              required serviceValue,
              required technicianName,
              required entryDate,
            }) {
              saved.add({
                'problem': problem,
                'budget': budget,
                'observation': observation,
                'warrantyDays': warrantyDays,
                'budgetFee': budgetFee,
                'serviceValue': serviceValue,
                'technicianName': technicianName,
                'entryDate': entryDate,
              });
            },
      );

      Future<void> fill(String identifier, String text) async {
        final field = _fieldIn(identifier);
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.enterText(field, text);
        await tester.pump();
      }

      await fill('orderDetails.budget', 'Novo orçamento técnico');
      await fill('orderDetails.serviceValue', '320,00');
      await tester.tap(find.bySemanticsIdentifier('orderDetails.save'));
      await tester.pumpAndSettle();

      expect(saved, hasLength(1));
      expect(saved.single['problem'], 'Teclado com teclas falhando');
      expect(saved.single['budget'], 'Novo orçamento técnico');
      expect(saved.single['serviceValue'], const Money.fromCents(32000));
      expect(saved.single['budgetFee'], isNull);
      expect(saved.single['entryDate'], isNull);
    },
  );

  testWidgets('OS comum com taxa coletada mostra pílula e trava a taxa', (
    tester,
  ) async {
    await _pumpEditView(
      tester,
      data: _data(feeCollected: true),
      onCancel: () {},
      onSave:
          ({
            required problem,
            required budget,
            required observation,
            required warrantyDays,
            required budgetFee,
            required serviceValue,
            required technicianName,
            required entryDate,
          }) {},
    );

    expect(find.text('Taxa coletada'), findsOneWidget);
    expect(
      tester.widget<TextField>(_fieldIn('orderDetails.budgetFee')).enabled,
      isFalse,
    );
    expect(
      tester.widget<TextField>(_fieldIn('orderDetails.serviceValue')).enabled,
      isTrue,
    );
  });
}
