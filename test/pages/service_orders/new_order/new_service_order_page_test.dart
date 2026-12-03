import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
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
import '../../../support/fixtures/device_statistics_fixture.dart';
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
      orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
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
      orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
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

  group(
    'NewServiceOrderPage with customerDeviceId and originOrderId (A13)',
    () {
      late FakeServiceOrderRepository orderRepo;
      late FakeCustomerDeviceRepository deviceRepo;
      late FakeCustomerRepository customerRepo;

      setUp(() {
        orderRepo = FakeServiceOrderRepository()
          ..onSearchAccessories = (_, _) async =>
              const Ok(AccessoriesResult(results: [], suggestions: []));
        orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
        deviceRepo = FakeCustomerDeviceRepository()
          ..onListByCustomer = (customerId) async => Ok([
            buildCustomerDeviceSummary(id: 501, customerId: customerId),
            buildCustomerDeviceSummary(id: 502, customerId: customerId),
          ]);
        customerRepo = FakeCustomerRepository()
          ..onGetCustomer = (customerId) async =>
              Ok(makeCustomerModel(customerId: customerId));
      });

      Future<void> pumpPage(
        WidgetTester tester, {
        int? customerDeviceId,
        int? originOrderId,
      }) async {
        configureDesktopTestViewport(tester);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ServiceOrderRepository>.value(value: orderRepo),
              Provider<CustomerDeviceRepository>.value(value: deviceRepo),
              Provider<CustomerRepository>.value(value: customerRepo),
              Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
              ChangeNotifierProvider(create: (_) => WsDrawerController()),
            ],
            child: MaterialApp(
              scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
              home: NewServiceOrderPage(
                customerId: 10,
                customerDeviceId: customerDeviceId,
                originOrderId: originOrderId,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('pré-seleciona o aparelho da OS e abre no Passo 2', (
        tester,
      ) async {
        final requestedOriginIds = <int>[];
        orderRepo.onGetById = (id) async {
          requestedOriginIds.add(id);
          return Ok(
            buildServiceOrder(
              id: id,
              status: StatusEnum.delivered,
              departureDate: DateTime.now().subtract(const Duration(days: 10)),
              warrantyDays: 90,
            ),
          );
        };

        await pumpPage(tester, customerDeviceId: 502, originOrderId: 1001);

        expect(requestedOriginIds, [1001]);
        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.bySemanticsIdentifier('newOrder.selectDevice.AP-502'),
            matching: find.text('Continuar com aparelho'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
            matching: find.text('Selecionar aparelho'),
          ),
          findsOneWidget,
        );
        expect(find.text('Continuar com aparelho'), findsOneWidget);
      });

      testWidgets(
        'sugere revisão com a OS entregue e envia a origem no payload',
        (tester) async {
          orderRepo.onGetById = (_) async => Ok(
            buildServiceOrder(
              id: 1001,
              status: StatusEnum.delivered,
              budget: 'Troca de placa',
              departureDate: DateTime.now().subtract(const Duration(days: 10)),
              warrantyDays: 90,
            ),
          );
          CreateServiceOrderInput? submitted;
          orderRepo.onOpen = (input, _) async {
            submitted = input;
            return Ok(buildServiceOrder(id: 2002));
          };

          await pumpPage(tester, customerDeviceId: 501, originOrderId: 1001);
          await tester.tap(
            find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
          );
          await tester.pumpAndSettle();

          expect(
            find.bySemanticsIdentifier('newOrder.problemInput'),
            findsOneWidget,
          );
          expect(find.text('Revisão / Retorno em garantia'), findsOneWidget);
          expect(find.textContaining('Vinculada à OS #1001'), findsOneWidget);
          expect(
            find.bySemanticsIdentifier('newOrder.inspectionFeeBlockedInput'),
            findsOneWidget,
          );
          final revisionSwitch = tester.widget<Switch>(
            find.descendant(
              of: find.bySemanticsIdentifier('newOrder.revisionSwitch'),
              matching: find.byType(Switch),
            ),
          );
          expect(revisionSwitch.value, isTrue);

          await tester.enterText(
            find.bySemanticsIdentifier('newOrder.problemInput'),
            'Não liga',
          );
          await tester.ensureVisible(
            find.bySemanticsIdentifier('newOrder.submitOrderButton'),
          );
          await tester.tap(
            find.bySemanticsIdentifier('newOrder.submitOrderButton'),
          );
          await tester.pumpAndSettle();

          expect(submitted?.customerDeviceId, 501);
          expect(submitted?.revision, isTrue);
          expect(submitted?.originOrderId, 1001);
          expect(submitted?.budgetFee, isNull);

          await tester.pump(const Duration(seconds: 5));
        },
      );

      testWidgets('permite desmarcar a revisão e cobrar a nova OS', (
        tester,
      ) async {
        orderRepo.onGetById = (_) async => Ok(
          buildServiceOrder(
            id: 1001,
            status: StatusEnum.delivered,
            departureDate: DateTime.now().subtract(const Duration(days: 10)),
            warrantyDays: 90,
          ),
        );
        CreateServiceOrderInput? submitted;
        orderRepo.onOpen = (input, _) async {
          submitted = input;
          return Ok(buildServiceOrder(id: 2002));
        };

        await pumpPage(tester, customerDeviceId: 501, originOrderId: 1001);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.bySemanticsIdentifier('newOrder.revisionSwitch'),
            matching: find.byType(Switch),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('newOrder.inspectionFeeInput'),
          findsOneWidget,
        );

        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          'Não liga',
        );
        await tester.ensureVisible(
          find.bySemanticsIdentifier('newOrder.submitOrderButton'),
        );
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.submitOrderButton'),
        );
        await tester.pumpAndSettle();

        expect(submitted?.customerDeviceId, 501);
        expect(submitted?.revision, isFalse);
        expect(submitted?.originOrderId, isNull);

        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('chip de acessório sugerido mostra a inicial maiúscula', (
        tester,
      ) async {
        orderRepo.onSearchAccessories = (_, _) async => const Ok(
          AccessoriesResult(
            results: [AccessoryItem(id: 1, name: 'cabo')],
            suggestions: [AccessoryItem(id: 1, name: 'cabo')],
          ),
        );

        await pumpPage(tester, customerDeviceId: 501);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('newOrder.accessoryChip.cabo'),
          findsOneWidget,
        );
        expect(find.text('Cabo'), findsOneWidget);
        expect(find.text('cabo'), findsNothing);
      });

      testWidgets('aparelho com OS aberta mantém o Passo 2 com aviso', (
        tester,
      ) async {
        deviceRepo.onListByCustomer = (customerId) async => Ok([
          buildCustomerDeviceSummary(
            id: 501,
            customerId: customerId,
            hasOpenOrder: true,
            openOrderId: 777,
          ),
        ]);

        await pumpPage(tester, customerDeviceId: 501, originOrderId: 1001);

        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsNothing,
        );
        expect(
          find.textContaining('já possui a OS #777 em aberto'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.deviceCard.AP-501'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
          findsNothing,
        );
        expect(find.text('Continuar com aparelho'), findsNothing);

        await tester.pump(const Duration(seconds: 5));
      });
    },
  );

  group('NewServiceOrderPage — ciclo médio de reparo (WORKS-12)', () {
    testWidgets('mostra o ciclo geral e o do tipo após selecionar o aparelho', (
      tester,
    ) async {
      configureDesktopTestViewport(tester);

      final orderRepo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      orderRepo.onGetStatistics = () async => Ok(
        makeDeviceStatistics(
          operationalAlerts: const OperationalAlerts(
            averageRepairDays: 4.2,
            averageRepairDaysByDeviceType: [
              AverageRepairDaysByDeviceType(
                deviceTypeId: 1,
                deviceTypeName: 'Televisor',
                averageDays: 3.1,
                sampleCount: 12,
              ),
            ],
          ),
        ),
      );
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

      expect(
        find.bySemanticsIdentifier('newOrder.repairCycle.general'),
        findsOneWidget,
      );
      expect(
        find.text('Ciclo médio de reparo: 4,2 dias (últimos 90 dias)'),
        findsOneWidget,
      );

      await tester.tap(
        find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.repairCycle.deviceType'),
        findsOneWidget,
      );
      expect(
        find.text('Ciclo médio para Televisor: 3,1 dias · 12 OS'),
        findsOneWidget,
      );
    });
  });
}
