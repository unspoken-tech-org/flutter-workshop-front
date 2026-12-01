import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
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
              customerDevices: const [],
              selectedDevice: null,
              newDeviceDraft: draft,
              showNewDeviceForm: true,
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
}
