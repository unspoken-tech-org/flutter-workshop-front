import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/widgets/duplicate_group_card.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/widgets/duplicate_merge_header.dart';
import 'package:flutter_workshop_front/widgets/service_order/ws_order_card.dart';

import '../../../../support/fixtures/service_order_fixture.dart';
import '../../../../support/widget_test_harness.dart';

void main() {
  group('DuplicateGroupCard', () {
    testWidgets(
      'usa WsOrderCard da última OS e mostra etiqueta/S-N com ícones',
      (tester) async {
        await _pumpCard(tester, item: _sessionItem(_threeDeviceGroup()));

        expect(find.text('Carlos Eduardo Lima'), findsOneWidget);
        expect(find.text('Ventilador Arno VE40 · Branco'), findsOneWidget);
        expect(find.text('Sala'), findsOneWidget);
        expect(find.text('S/N: SN-VE-1234'), findsOneWidget);
        expect(find.byType(WsOrderCard), findsNWidgets(3));

        final orderCard = tester.widget<WsOrderCard>(
          find.byWidgetPredicate(
            (widget) => widget is WsOrderCard && widget.orderNumber == 988,
          ),
        );
        expect(orderCard.showCustomer, isFalse);
        expect(orderCard.showDevice, isFalse);
        expect(orderCard.showChevron, isTrue);
        expect(orderCard.trailingValue, const Money.fromCents(14000));
        expect(find.text('+ 1 outra(s) OS neste aparelho'), findsOneWidget);
      },
    );

    testWidgets('marca e desmarca absorção em grupo de 3 aparelhos', (
      tester,
    ) async {
      int? lastTarget;
      Set<int>? lastAbsorbed;
      await _pumpCard(
        tester,
        item: _sessionItem(_threeDeviceGroup()),
        onSelectionChanged: (target, absorbed) {
          lastTarget = target;
          lastAbsorbed = absorbed;
        },
      );

      expect(find.text('Será absorvido'), findsNWidgets(2));
      expect(
        find.text(
          'Destino: AP-702 · 2 aparelho(s) selecionado(s) para absorver.',
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.bySemanticsIdentifier(
          'duplicates.group.12-702_705_709.absorb.709',
        ),
      );
      await tester.pump();
      expect(lastTarget, 702);
      expect(lastAbsorbed, {705});
      expect(find.text('Será absorvido'), findsOneWidget);
      expect(
        find.text(
          'Destino: AP-702 · 1 aparelho(s) selecionado(s) para absorver.',
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.bySemanticsIdentifier(
          'duplicates.group.12-702_705_709.target.705',
        ),
      );
      await tester.pump();
      expect(lastTarget, 705);
      expect(lastAbsorbed, isEmpty);
      expect(
        find.text('Selecione ao menos 1 aparelho para absorver em AP-705.'),
        findsOneWidget,
      );
    });

    testWidgets('abre o diálogo de confirmação e devolve destino/absorvidos', (
      tester,
    ) async {
      int? confirmedTarget;
      Set<int>? confirmedAbsorbed;
      await _pumpCard(
        tester,
        item: _sessionItem(_threeDeviceGroup()),
        onMergeConfirmed: (target, absorbed) {
          confirmedTarget = target;
          confirmedAbsorbed = absorbed;
        },
      );

      await tester.tap(
        find.bySemanticsIdentifier(
          'duplicates.group.12-702_705_709.absorb.709',
        ),
      );
      await tester.pump();
      await tester.tap(
        find.bySemanticsIdentifier('duplicates.group.12-702_705_709.merge'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Confirmar unificação'), findsWidgets);
      expect(
        find.textContaining('para AP-702 e AP-705 será removido.'),
        findsOneWidget,
      );
      await tester.tap(
        find.bySemanticsIdentifier('duplicates.dialog.12-702_705_709.confirm'),
      );
      await tester.pumpAndSettle();

      expect(confirmedTarget, 702);
      expect(confirmedAbsorbed, {705});
    });

    testWidgets('grupo pulado não interage e mostra desfazer decisão', (
      tester,
    ) async {
      var undone = false;
      await _pumpCard(
        tester,
        item: _sessionItem(
          _threeDeviceGroup(),
          resolution: DuplicateGroupResolution.skipped,
        ),
        onUndo: () => undone = true,
      );

      expect(find.text('Pulado nesta sessão'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('duplicates.group.12-702_705_709.undo'),
        findsOneWidget,
      );
      expect(find.text('Pular por agora'), findsNothing);
      await tester.tap(
        find.bySemanticsIdentifier('duplicates.group.12-702_705_709.undo'),
      );
      await tester.pump();
      expect(undone, isTrue);
    });

    testWidgets('aparelho sem OS mostra N OS registrada(s)', (tester) async {
      final group = DuplicateCandidateGroup(
        customerId: 12,
        customerName: 'Carlos Eduardo Lima',
        typeName: 'Ventilador',
        brandName: 'Arno',
        modelName: 'VE40',
        colors: const [CustomerDeviceColor(id: 3, name: 'Branco')],
        devices: [
          buildCustomerDeviceSummary(id: 702, customerId: 12, orderCount: 0),
          buildCustomerDeviceSummary(id: 705, customerId: 12, orderCount: 0),
        ],
      );
      await _pumpCard(tester, item: _sessionItem(group));

      expect(find.byType(WsOrderCard), findsNothing);
      expect(find.text('0 OS registrada(s)'), findsNWidgets(2));
    });
  });
}

DuplicateGroupSessionItem _sessionItem(
  DuplicateCandidateGroup group, {
  DuplicateGroupResolution resolution = DuplicateGroupResolution.pending,
}) {
  return DuplicateGroupSessionItem(
    id: '${group.customerId}-${group.devices.map((d) => d.id).join('_')}',
    group: group,
    resolution: resolution,
  );
}

DuplicateCandidateGroup _threeDeviceGroup() {
  const colors = [CustomerDeviceColor(id: 3, name: 'Branco')];
  CustomerDeviceOrderSummary order(int id, int cents) =>
      CustomerDeviceOrderSummary(
        id: id,
        status: StatusEnum.delivered,
        entryDate: DateTime(2026, 7, 10),
        problem: 'Troca do capacitor de partida',
        budgetFee: Money.zero,
        serviceValue: Money.fromCents(cents),
        revision: false,
        urgency: false,
      );
  return DuplicateCandidateGroup(
    customerId: 12,
    customerName: 'Carlos Eduardo Lima',
    typeName: 'Ventilador',
    brandName: 'Arno',
    modelName: 'VE40',
    colors: colors,
    devices: [
      buildCustomerDeviceSummary(
        id: 702,
        customerId: 12,
        typeId: 3,
        typeName: 'Ventilador',
        brandId: 3,
        brandName: 'Arno',
        modelId: 3,
        modelName: 'VE40',
        colors: colors,
        label: 'Sala',
        serialNumber: 'SN-VE-1234',
        orderCount: 2,
        lastOrder: order(988, 14000),
      ),
      buildCustomerDeviceSummary(
        id: 705,
        customerId: 12,
        typeId: 3,
        typeName: 'Ventilador',
        brandId: 3,
        brandName: 'Arno',
        modelId: 3,
        modelName: 'VE40',
        colors: colors,
        orderCount: 1,
        lastOrder: order(871, 8500),
      ),
      buildCustomerDeviceSummary(
        id: 709,
        customerId: 12,
        typeId: 3,
        typeName: 'Ventilador',
        brandId: 3,
        brandName: 'Arno',
        modelId: 3,
        modelName: 'VE40',
        colors: colors,
        orderCount: 1,
        lastOrder: order(720, 6500),
      ),
    ],
  );
}

Future<void> _pumpCard(
  WidgetTester tester, {
  required DuplicateGroupSessionItem item,
  void Function(int targetDeviceId, Set<int> absorbedDeviceIds)?
  onMergeConfirmed,
  void Function(int targetDeviceId, Set<int> absorbedDeviceIds)?
  onSelectionChanged,
  VoidCallback? onUndo,
}) async {
  configureDesktopTestViewport(tester, size: const Size(1280, 900));
  await tester.pumpWidget(
    MaterialApp(
      theme: WsTheme.light(),
      home: Scaffold(
        backgroundColor: WsColors.surfaceSubtle,
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: DuplicateGroupCard(
            item: item,
            onMergeConfirmed: onMergeConfirmed ?? (_, _) {},
            onSelectionChanged: onSelectionChanged,
            onSkip: () {},
            onUndo: onUndo ?? () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
