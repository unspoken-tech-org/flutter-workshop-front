import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:provider/provider.dart';

import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fixtures/service_order_fixture.dart';

void main() {
  testWidgets(
    'ServiceOrderDetailsPage enforces Decision 13 (revision payment disabled, expired revision confirm, delivery warranty modal)',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final orderRepo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      orderRepo.onGetById = (_) async => Ok(
        buildServiceOrder(
          id: 1001,
          status: StatusEnum.ready,
          revision: true,
          warrantyDays: 90,
          warrantyUntil: DateTime(2026, 10, 1),
          inWarranty: false,
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
            Provider<CustomerDeviceRepository>.value(
              value: FakeCustomerDeviceRepository(),
            ),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: const MaterialApp(
            home: ServiceOrderDetailsPage(orderId: 1001),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Payment disabled message on revision (Decision 13)
      expect(
        find.text('Revisão é sem cobrança. Desmarque a revisão para cobrar.'),
        findsWidgets,
      );
      // Expired warranty badge (Decision 13)
      expect(find.textContaining('Garantia: 90 dias'), findsOneWidget);

      // Open status selector and select Entregue -> shows warranty modal
      await tester.tap(find.text('Pronto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Entregue'));
      await tester.pumpAndSettle();

      expect(find.text('Confirmar entrega'), findsWidgets);
      expect(
        find.textContaining('A garantia deste aparelho é de 90 dias'),
        findsOneWidget,
      );
    },
  );
}
