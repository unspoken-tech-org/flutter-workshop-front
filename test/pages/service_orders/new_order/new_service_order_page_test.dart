import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:provider/provider.dart';

import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_customer_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fixtures/customer_fixture.dart';
import '../../../support/fixtures/service_order_fixture.dart';
import '../../../support/widget_test_harness.dart';

void main() {
  group('NewServiceOrderPage with customerId (D-17)', () {
    testWidgets('opens step 2 with the customer loaded from the record', (
      tester,
    ) async {
      configureDesktopTestViewport(tester);

      final orderRepo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onListByCustomer = (customerId) async =>
            Ok([buildCustomerDeviceSummary(id: 501, customerId: customerId)]);
      final customerRepo = FakeCustomerRepository()
        ..onGetCustomer = (customerId) async =>
            Ok(makeCustomerModel(customerId: customerId));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<CustomerDeviceRepository>.value(value: deviceRepo),
            Provider<CustomerRepository>.value(value: customerRepo),
            Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: const MaterialApp(home: NewServiceOrderPage(customerId: 10)),
        ),
      );
      await tester.pumpAndSettle();

      expect(customerRepo.requestedCustomerIds, [10]);
      expect(find.bySemanticsIdentifier('newOrder.deviceStep'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('newOrder.selectedCustomer'),
        findsOneWidget,
      );
      expect(find.text('Passo 2 — Aparelho de Maria Silva'), findsOneWidget);
      expect(find.text('AP-501'), findsWidgets);
      expect(
        find.bySemanticsIdentifier('newOrder.customerSearch'),
        findsNothing,
      );
    });

    testWidgets('fails back to step 1 with a warning when the load fails', (
      tester,
    ) async {
      configureDesktopTestViewport(tester);

      final orderRepo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      final customerRepo = FakeCustomerRepository()
        ..onGetCustomer = (_) async => const Err(NetworkFailure());

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<CustomerDeviceRepository>.value(
              value: FakeCustomerDeviceRepository(),
            ),
            Provider<CustomerRepository>.value(value: customerRepo),
            Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: MaterialApp(
            scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
            home: const NewServiceOrderPage(customerId: 99),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(customerRepo.requestedCustomerIds, [99]);
      expect(find.bySemanticsIdentifier('newOrder.deviceStep'), findsNothing);
      expect(
        find.bySemanticsIdentifier('newOrder.customerSearch'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Não foi possível carregar o cliente. Selecione-o para continuar.',
        ),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 5));
    });
  });
}
