import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/label_scan/label_scan_result.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_flow.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/device_step_section.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:provider/provider.dart';

import '../../../../support/fakes/fake_catalog_repository.dart';
import '../../../../support/widget_test_harness.dart';

const _scanId = '6f1c0000-0000-4000-8000-000000000001';

const _result = LabelScanResult(
  scanId: _scanId,
  extracted: LabelScanExtracted(
    brand: LabelScanField(value: 'Electrolux', confidence: 0.98),
    model: LabelScanField(value: 'ERG22X', confidence: 0.5),
    labelType: LabelScanField(value: 'Aspirador robô', confidence: 0.9),
    serialNumber: LabelScanField(value: '32201158', confidence: 0.95),
    voltage: LabelScanField(value: 'V127', confidence: 0.9),
  ),
  suggestion: LabelScanSuggestion(
    brand: LabelScanCatalogMatch(value: 'electrolux', id: 345),
    serialNumber: '32201158',
    voltage: DeviceVoltage.v127,
  ),
  serialOnOtherCustomer: true,
);

void main() {
  late List<LabelScanOutcome?> outcomes;

  Future<void> pump(
    WidgetTester tester, {
    NewDeviceDraft? draft,
    Size size = const Size(1280, 1600),
    TextScaler? textScaler,
  }) async {
    await pumpAppWidget(
      tester,
      surfaceSize: size,
      textScaler: textScaler,
      MultiProvider(
        providers: [
          Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
          Provider<NewOrderCatalog>.value(value: const NewOrderCatalog()),
        ],
        child: Scaffold(
          body: SingleChildScrollView(
            child: DeviceStepSection(
              customer: const NewOrderCustomer(id: 1, name: 'Ana', phone: '1'),
              customerDevices: const [],
              selectedDevice: null,
              newDeviceDraft: draft ?? NewDeviceDraft(),
              showNewDeviceForm: true,
              onSelectExistingDevice: (_) {},
              onCloneDevice: (_) {},
              onOpenBlankNewDevice: () {},
              onCancelNewDevice: () {},
              onConfirmNewDevice: (_) {},
              onBackToCustomer: () {},
              onScanLabel: () async => outcomes.removeAt(0),
            ),
          ),
        ),
      ),
    );
  }

  String fieldText(WidgetTester tester, String id) {
    final field = find.descendant(
      of: find.bySemanticsIdentifier(id),
      matching: find.byType(EditableText),
    );
    return tester.widget<EditableText>(field.first).controller.text;
  }

  Future<void> scan(WidgetTester tester) async {
    await tester.tap(find.bySemanticsIdentifier('newOrder.scanLabel'));
    await tester.pumpAndSettle();
  }

  testWidgets('sem onScanLabel o botão não aparece', (tester) async {
    await pumpAppWidget(
      tester,
      MultiProvider(
        providers: [
          Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
          Provider<NewOrderCatalog>.value(value: const NewOrderCatalog()),
        ],
        child: Scaffold(
          body: SingleChildScrollView(
            child: DeviceStepSection(
              customer: const NewOrderCustomer(id: 1, name: 'Ana', phone: '1'),
              customerDevices: const [],
              selectedDevice: null,
              newDeviceDraft: NewDeviceDraft(),
              showNewDeviceForm: true,
              onSelectExistingDevice: (_) {},
              onCloneDevice: (_) {},
              onOpenBlankNewDevice: () {},
              onCancelNewDevice: () {},
              onConfirmNewDevice: (_) {},
              onBackToCustomer: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.bySemanticsIdentifier('newOrder.scanLabel'), findsNothing);
  });

  testWidgets('preenche: match seleciona, sem match vira consulta/dica, '
      'destaca baixa confiança e avisa série de outro cliente', (tester) async {
    outcomes = [const LabelScanFill(_result)];
    await pump(tester);
    await scan(tester);

    expect(
      fieldText(tester, 'newOrder.newDeviceBrand').toLowerCase(),
      'electrolux',
    );
    expect(fieldText(tester, 'newOrder.newDeviceModel'), 'ERG22X');
    expect(fieldText(tester, 'newOrder.newDeviceType'), isEmpty);
    expect(find.textContaining('Aspirador robô'), findsOneWidget);
    expect(fieldText(tester, 'newOrder.newDeviceSerial'), '32201158');
    expect(find.text('127V'), findsWidgets);
    expect(
      find.bySemanticsIdentifier('labelScan.lowConfidence.model'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('labelScan.lowConfidence.brand'),
      findsNothing,
    );
    expect(
      find.bySemanticsIdentifier('labelScan.serialOnOtherCustomerWarning'),
      findsOneWidget,
    );
  });

  testWidgets('modelId sugerido não é aplicado sobre marca divergente já '
      'selecionada', (tester) async {
    outcomes = [
      const LabelScanFill(
        LabelScanResult(
          scanId: _scanId,
          extracted: LabelScanExtracted(
            model: LabelScanField(value: 'ERG22X', confidence: 0.9),
          ),
          suggestion: LabelScanSuggestion(
            model: LabelScanCatalogMatch(value: 'erg22', id: 77),
          ),
        ),
      ),
    ];
    await pump(tester, draft: NewDeviceDraft(brandId: 9, brand: 'philco'));
    await scan(tester);

    expect(
      fieldText(tester, 'newOrder.newDeviceBrand').toLowerCase(),
      'philco',
    );
    // Sem `brand.matched`, o modelo vira texto livre (sem `modelId`).
    expect(fieldText(tester, 'newOrder.newDeviceModel'), 'ERG22X');
  });

  testWidgets('erro/qualidade: descarta a leitura e preserva o digitado', (
    tester,
  ) async {
    outcomes = [const LabelScanFill(_result), const LabelScanDiscarded()];
    await pump(tester, draft: NewDeviceDraft(physicalNotes: 'risco na tampa'));
    await scan(tester);
    await scan(tester);

    expect(fieldText(tester, 'newOrder.newDeviceSerial'), '32201158');
    expect(
      find.bySemanticsIdentifier('labelScan.serialOnOtherCustomerWarning'),
      findsNothing,
    );
    expect(
      find.bySemanticsIdentifier('labelScan.lowConfidence.model'),
      findsNothing,
    );
  });

  testWidgets('360px com texto 2.0 preenchido sem overflow', (tester) async {
    outcomes = [const LabelScanFill(_result)];
    await pump(
      tester,
      size: const Size(360, 2400),
      textScaler: const TextScaler.linear(2),
    );
    await scan(tester);
    expect(tester.takeException(), isNull);
  });
}
