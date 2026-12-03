import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/types_brands_models/types_brands_models.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/device_step_section.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:provider/provider.dart';

import '../../../../support/fakes/fake_catalog_repository.dart';
import '../../../../support/fixtures/page_fixture.dart';
import '../../../../support/widget_test_harness.dart';

void main() {
  const customer = NewOrderCustomer(
    id: 1,
    name: 'Ana Beatriz',
    phone: '15999998888',
  );

  Future<void> pumpSection(
    WidgetTester tester, {
    required NewDeviceDraft? draft,
    required void Function(NewDeviceDraft draft) onConfirm,
    FakeCatalogRepository? catalog,
    List<NewOrderDevice> customerDevices = const [],
    OperationalAlerts? operationalAlerts,
  }) async {
    await pumpAppWidget(
      tester,
      MultiProvider(
        providers: [
          Provider<CatalogRepository>.value(
            value: catalog ?? FakeCatalogRepository(),
          ),
          Provider<NewOrderCatalog>.value(value: const NewOrderCatalog()),
        ],
        child: Scaffold(
          body: SingleChildScrollView(
            child: DeviceStepSection(
              customer: customer,
              customerDevices: customerDevices,
              selectedDevice: null,
              newDeviceDraft: draft,
              showNewDeviceForm: true,
              operationalAlerts: operationalAlerts,
              onSelectExistingDevice: (_) {},
              onOpenExistingOrder: (_) {},
              onCloneDevice: (_) {},
              onOpenBlankNewDevice: () {},
              onCancelNewDevice: () {},
              onConfirmNewDevice: onConfirm,
              onBackToCustomer: () {},
            ),
          ),
        ),
      ),
    );
  }

  Future<void> tapConfirm(WidgetTester tester) async {
    final confirm = find.bySemanticsIdentifier('newOrder.confirmNewDevice');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
  }

  testWidgets('texto digitado sem seleção não avança o formulário', (
    tester,
  ) async {
    final confirmed = <NewDeviceDraft>[];

    await pumpSection(
      tester,
      draft: NewDeviceDraft(),
      onConfirm: confirmed.add,
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.bySemanticsIdentifier('newOrder.newDeviceType'),
      'Lava',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    await tapConfirm(tester);

    expect(find.text('Selecione um tipo de aparelho'), findsOneWidget);
    expect(confirmed, isEmpty);
  });

  testWidgets('item escolhido libera o campo de tipo para o próximo erro', (
    tester,
  ) async {
    final catalog = FakeCatalogRepository()
      ..onSearchTypes =
          (query, {page = 0, size = 15, forceRefresh = false}) async =>
              Ok(makePage([Type(idType: 1, type: 'Lavadora')]));

    await pumpSection(
      tester,
      draft: NewDeviceDraft(),
      onConfirm: (_) {},
      catalog: catalog,
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.bySemanticsIdentifier('newOrder.newDeviceType'),
      'Lava',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsIdentifier('newOrder.newDeviceType.1'));
    await tester.pumpAndSettle();

    await tapConfirm(tester);

    expect(find.text('Selecione um tipo de aparelho'), findsNothing);
    expect(find.text('Selecione uma marca'), findsOneWidget);
  });

  testWidgets('clonar aparelho restaura as seleções do catálogo', (
    tester,
  ) async {
    final confirmed = <NewDeviceDraft>[];

    await pumpSection(
      tester,
      draft: NewDeviceDraft(
        typeId: 1,
        type: 'Lavadora',
        brandId: 2,
        brand: 'LG',
        modelId: 3,
        model: 'Lavadora Turbo',
        colors: ['Branco'],
        label: 'Clone E2E',
        clonedFromExisting: true,
        sourceApCode: 'AP-7',
      ),
      onConfirm: confirmed.add,
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('newOrder.newDeviceType.clear'),
      findsOneWidget,
    );

    await tapConfirm(tester);

    expect(find.text('Selecione um tipo de aparelho'), findsNothing);
    expect(find.text('Selecione uma marca'), findsNothing);
    expect(find.text('Selecione um modelo'), findsNothing);
    expect(confirmed.single.typeId, 1);
    expect(confirmed.single.type, 'Lavadora');
    expect(confirmed.single.brand, 'LG');
    expect(confirmed.single.model, 'Lavadora Turbo');
  });

  group('identificação do aparelho', () {
    NewDeviceDraft selectedDraft() => NewDeviceDraft(
      typeId: 1,
      type: 'Lavadora',
      brandId: 2,
      brand: 'LG',
      modelId: 3,
      model: 'Lavadora Turbo',
      colors: ['Branco'],
    );

    const identical = NewOrderDevice(
      customerDeviceId: 9,
      apCode: 'AP-0009',
      customerId: 1,
      typeId: 1,
      type: 'Lavadora',
      brandId: 2,
      brand: 'LG',
      modelId: 3,
      model: 'Lavadora Turbo',
      colors: ['Branco'],
      label: '',
      physicalNotes: '',
      inWarranty: false,
    );

    testWidgets('fica escondida e opcional sem aparelho igual do cliente', (
      tester,
    ) async {
      final confirmed = <NewDeviceDraft>[];

      await pumpSection(
        tester,
        draft: selectedDraft(),
        onConfirm: confirmed.add,
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.newDeviceLabel'),
        findsNothing,
      );
      expect(
        find.bySemanticsIdentifier('newOrder.addDeviceLabel'),
        findsOneWidget,
      );

      await tapConfirm(tester);

      expect(confirmed.single.label, isEmpty);
    });

    testWidgets('"Adicionar identificação" abre o campo opcional', (
      tester,
    ) async {
      await pumpSection(tester, draft: selectedDraft(), onConfirm: (_) {});
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsIdentifier('newOrder.addDeviceLabel'));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.newDeviceLabel'),
        findsOneWidget,
      );
      expect(find.text('Identificação / Etiqueta (opcional)'), findsOneWidget);
    });

    testWidgets('é obrigatória quando o cliente já tem aparelho igual', (
      tester,
    ) async {
      final confirmed = <NewDeviceDraft>[];

      await pumpSection(
        tester,
        draft: selectedDraft(),
        onConfirm: confirmed.add,
        customerDevices: const [identical],
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.addDeviceLabel'),
        findsNothing,
      );

      await tapConfirm(tester);

      expect(
        find.text(
          'Informe uma identificação para diferenciar os aparelhos iguais',
        ),
        findsOneWidget,
      );
      expect(confirmed, isEmpty);
    });
  });

  testWidgets('mostra o ciclo médio do tipo assim que ele é selecionado', (
    tester,
  ) async {
    final catalog = FakeCatalogRepository()
      ..onSearchTypes =
          (query, {page = 0, size = 15, forceRefresh = false}) async =>
              Ok(makePage([Type(idType: 1, type: 'Lavadora')]));

    await pumpSection(
      tester,
      draft: NewDeviceDraft(),
      onConfirm: (_) {},
      catalog: catalog,
      operationalAlerts: const OperationalAlerts(
        averageRepairDays: 4.2,
        averageRepairDaysByDeviceType: [
          AverageRepairDaysByDeviceType(
            deviceTypeId: 1,
            deviceTypeName: 'Lavadora',
            averageDays: 2,
            sampleCount: 3,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('newOrder.repairCycle.deviceType'),
      findsNothing,
    );

    await tester.enterText(
      find.bySemanticsIdentifier('newOrder.newDeviceType'),
      'Lava',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('newOrder.newDeviceType.1'));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('newOrder.repairCycle.deviceType'),
      findsOneWidget,
    );
    expect(
      find.text('Ciclo médio para Lavadora: 2,0 dias · 3 OS'),
      findsOneWidget,
    );
  });
}
