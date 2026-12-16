import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/route/ws_route_observer.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart'
    as pageable;
import 'package:flutter_workshop_front/pages/customers/all_customers/all_customers_page.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_page.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_customer_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../../support/fixtures/customer_fixture.dart';
import '../../../support/fixtures/device_statistics_fixture.dart';
import '../../../support/fixtures/notification_template_fixture.dart';
import '../../../support/fixtures/service_order_fixture.dart';
import '../../../support/fixtures/whatsapp_session_fixture.dart';
import '../../../support/widget_test_harness.dart';

void main() {
  _leaveAndKeyboardGroups();
  _mobileGroups();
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
            Provider<WhatsAppSessionRepository>.value(
              value: FakeWhatsAppSessionRepository(),
            ),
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
      expect(find.text('Aparelho de Maria Silva'), findsOneWidget);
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
            Provider<WhatsAppSessionRepository>.value(
              value: FakeWhatsAppSessionRepository(),
            ),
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
        bool startAtOrderStep = false,
      }) async {
        configureDesktopTestViewport(tester);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ServiceOrderRepository>.value(value: orderRepo),
              Provider<WhatsAppSessionRepository>.value(
                value: FakeWhatsAppSessionRepository(),
              ),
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
                startAtOrderStep: startAtOrderStep,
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
            matching: find.text('Selecionar aparelho'),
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
          expect(
            find.text('Esta OS é uma revisão (retorno de garantia)'),
            findsOneWidget,
          );
          expect(find.textContaining('Vinculada à OS-1001'), findsOneWidget);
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
          expect(find.text('Sim (origem OS-1001)'), findsOneWidget);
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

        final revisionSwitch = find.descendant(
          of: find.bySemanticsIdentifier('newOrder.revisionSwitch'),
          matching: find.byType(Switch),
        );
        await tester.ensureVisible(revisionSwitch);
        await tester.pumpAndSettle();
        await tester.tap(revisionSwitch);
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

      testWidgets('startAtOrderStep abre direto nos dados da OS', (
        tester,
      ) async {
        orderRepo.onGetNotificationTemplate = (key) async => Ok(
          NotificationTemplate(key: key, body: 'Olá {cliente}', enabled: true),
        );
        orderRepo.onGetStatistics = () async => Ok(
          makeDeviceStatistics(
            operationalAlerts: const OperationalAlerts(
              averageRepairDays: 4.2,
              averageRepairDaysByDeviceType: [
                AverageRepairDaysByDeviceType(
                  deviceTypeId: 1,
                  deviceTypeName: 'Televisor',
                  averageDays: 3.5,
                  sampleCount: 12,
                ),
              ],
            ),
          ),
        );

        await pumpPage(tester, customerDeviceId: 501, startAtOrderStep: true);

        expect(find.bySemanticsIdentifier('newOrder.deviceStep'), findsNothing);
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsOneWidget,
        );
        expect(find.textContaining('AP-501'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('newOrder.notifyCustomer'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.repairCycle.deviceType'),
          findsOneWidget,
        );
        expect(find.textContaining('12 OS'), findsNothing);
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
          find.textContaining('já possui a OS-0777 em aberto'),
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

        await tester.pump(const Duration(seconds: 5));
      });
    },
  );

  group('NewServiceOrderPage — confirmação automática por WhatsApp', () {
    late FakeServiceOrderRepository orderRepo;
    CreateServiceOrderInput? submitted;

    Future<void> pumpAtOrderStep(
      WidgetTester tester, {
      required bool templateEnabled,
      bool whatsAppConnected = true,
    }) async {
      submitted = null;
      orderRepo = FakeServiceOrderRepository()
        ..onGetNotificationTemplate = (key) async => Ok(
          NotificationTemplate(
            key: key,
            body: 'Olá {cliente}',
            enabled: templateEnabled,
          ),
        );
      orderRepo.onSearchAccessories = (_, _) async =>
          const Ok(AccessoriesResult(results: [], suggestions: []));
      orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      orderRepo.onOpen = (input, _) async {
        submitted = input;
        return Ok(buildServiceOrder(id: 2002));
      };
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onListByCustomer = (customerId) async =>
            Ok([buildCustomerDeviceSummary(id: 501, customerId: customerId)]);
      final customerRepo = FakeCustomerRepository()
        ..onGetCustomer = (customerId) async => Ok(
          makeCustomerModel(
            customerId: customerId,
            phones: [
              PhoneModel(idCellphone: 1, number: '11999990000', main: true),
              PhoneModel(
                idCellphone: 2,
                number: '11988887777',
                main: false,
                name: 'Esposa',
              ),
            ],
          ),
        );

      configureDesktopTestViewport(tester);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<WhatsAppSessionRepository>.value(
              value: FakeWhatsAppSessionRepository(
                statusResult: Ok(
                  buildWhatsAppSession(connected: whatsAppConnected),
                ),
              ),
            ),
            Provider<CustomerDeviceRepository>.value(value: deviceRepo),
            Provider<CustomerRepository>.value(value: customerRepo),
            Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: MaterialApp(
            scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
            home: const NewServiceOrderPage(customerId: 10),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
      );
      await tester.pumpAndSettle();
    }

    Future<void> submit(WidgetTester tester) async {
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
    }

    testWidgets(
      'template habilitado: checkbox marcado e seletor com o apelido; envia sem modal extra',
      (tester) async {
        await pumpAtOrderStep(tester, templateEnabled: true);

        final checkbox = tester.widget<Switch>(
          find.descendant(
            of: find.bySemanticsIdentifier('newOrder.notifyCustomer'),
            matching: find.byType(Switch),
          ),
        );
        expect(checkbox.value, isTrue);
        expect(
          find.text('Enviar confirmação por WhatsApp ao cliente'),
          findsOneWidget,
        );
        expect(find.textContaining('Telefone principal'), findsOneWidget);

        await tester.ensureVisible(
          find.bySemanticsIdentifier('newOrder.notifyPhone'),
        );
        await tester.tap(find.bySemanticsIdentifier('newOrder.notifyPhone'));
        await tester.pumpAndSettle();
        // Toca o rótulo do item (hit-testável) em vez do nó de semântica que
        // envolve o conteúdo, evitando o aviso "would not hit test".
        final option = find
            .bySemanticsIdentifier('newOrder.notifyPhone.2')
            .last;
        await tester.tap(
          find.descendant(of: option, matching: find.byType(Text)).first,
        );
        await tester.pumpAndSettle();

        await submit(tester);

        expect(submitted?.notifyCustomer, isTrue);
        expect(submitted?.notifyPhoneId, 2);
        expect(find.byType(AlertDialog), findsNothing);

        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets('desmarcar o checkbox envia notifyCustomer=false', (
      tester,
    ) async {
      await pumpAtOrderStep(tester, templateEnabled: true);

      await tester.ensureVisible(
        find.bySemanticsIdentifier('newOrder.notifyCustomer'),
      );
      await tester.tap(find.bySemanticsIdentifier('newOrder.notifyCustomer'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('newOrder.notifyPhone'), findsNothing);

      await submit(tester);

      expect(submitted?.notifyCustomer, isFalse);
      expect(submitted?.notifyPhoneId, isNull);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets(
      'template desabilitado: checkbox bloqueado e desmarcado com aviso, sem envio',
      (tester) async {
        await pumpAtOrderStep(tester, templateEnabled: false);

        final checkbox = tester.widget<Switch>(
          find.descendant(
            of: find.bySemanticsIdentifier('newOrder.notifyCustomer'),
            matching: find.byType(Switch),
          ),
        );
        expect(checkbox.value, isFalse);
        expect(checkbox.onChanged, isNull);
        expect(
          find.bySemanticsIdentifier('newOrder.notifyBlocked'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Envio automático desabilitado. Ative em Configurações → Mensagens.',
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.notifyPhone'),
          findsNothing,
        );

        await submit(tester);

        expect(submitted, isNotNull);
        expect(submitted!.toJson().containsKey('notifyCustomer'), isFalse);

        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'WhatsApp desconectado: checkbox bloqueado e desmarcado com aviso, sem envio',
      (tester) async {
        await pumpAtOrderStep(
          tester,
          templateEnabled: true,
          whatsAppConnected: false,
        );

        final checkbox = tester.widget<Switch>(
          find.descendant(
            of: find.bySemanticsIdentifier('newOrder.notifyCustomer'),
            matching: find.byType(Switch),
          ),
        );
        expect(checkbox.value, isFalse);
        expect(checkbox.onChanged, isNull);
        expect(
          find.text(
            'A sessão do WhatsApp caiu. Reconecte em Configurações → Mensagens.',
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.notifyPhone'),
          findsNothing,
        );

        await submit(tester);

        expect(submitted, isNotNull);
        expect(submitted!.toJson().containsKey('notifyCustomer'), isFalse);

        await tester.pump(const Duration(seconds: 5));
      },
    );
  });

  group('NewServiceOrderPage — ciclo médio de reparo (WORKS-12)', () {
    testWidgets('mostra ciclo geral e do tipo só na etapa Dados da OS', (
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
            Provider<WhatsAppSessionRepository>.value(
              value: FakeWhatsAppSessionRepository(),
            ),
            Provider<CustomerDeviceRepository>.value(value: deviceRepo),
            Provider<CustomerRepository>.value(value: customerRepo),
            Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: const MaterialApp(home: NewServiceOrderPage(customerId: 10)),
        ),
      );
      await tester.pumpAndSettle();

      // WORKS-20: nada de ciclo médio no topo nem no passo do aparelho.
      expect(
        find.bySemanticsIdentifier('newOrder.repairCycle.general'),
        findsNothing,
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
        find.bySemanticsIdentifier('newOrder.repairCycle.general'),
        findsOneWidget,
      );
      expect(
        find.text('Referência de prazo · Últimos 90 dias'),
        findsOneWidget,
      );
      expect(find.text('4 dias'), findsOneWidget);
      expect(find.text('Televisor'), findsWidgets);
      expect(find.text('3 dias'), findsOneWidget);
      expect(find.text('12 OS'), findsNothing);

      final generalSize = tester.getSize(
        find.bySemanticsIdentifier('newOrder.repairCycle.general'),
      );
      final typeSize = tester.getSize(
        find.bySemanticsIdentifier('newOrder.repairCycle.deviceType'),
      );
      expect(typeSize.height, generalSize.height);
    });
  });

  testWidgets(
    'volta de outra rota relê template/WhatsApp e preserva o formulário',
    (tester) async {
      configureDesktopTestViewport(tester);

      var templateCalls = 0;
      final orderRepo = FakeServiceOrderRepository();
      orderRepo.onSearchAccessories = (_, _) async =>
          const Ok(AccessoriesResult(results: [], suggestions: []));
      orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      orderRepo.onGetNotificationTemplate = (key) async {
        templateCalls++;
        return Ok(buildNotificationTemplate(key: key, enabled: true));
      };
      final sessionRepo = FakeWhatsAppSessionRepository();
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
            Provider<WhatsAppSessionRepository>.value(value: sessionRepo),
            Provider<CustomerDeviceRepository>.value(value: deviceRepo),
            Provider<CustomerRepository>.value(value: customerRepo),
            Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: MaterialApp(
            navigatorObservers: [wsRouteObserver],
            home: const NewServiceOrderPage(
              customerId: 10,
              customerDeviceId: 501,
              startAtOrderStep: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(templateCalls, 1);
      await tester.enterText(
        find.bySemanticsIdentifier('newOrder.problemInput'),
        'Tela quebrada',
      );
      await tester.pump();

      Switch notifyCheckbox() => tester.widget<Switch>(
        find.descendant(
          of: find.bySemanticsIdentifier('newOrder.notifyCustomer'),
          matching: find.byType(Switch),
        ),
      );
      expect(notifyCheckbox().onChanged, isNotNull);

      // O usuário foi a Configurações e desconectou o WhatsApp.
      sessionRepo.statusResult = Ok(buildWhatsAppSession(connected: false));

      final state = tester.state<State<NewServiceOrderPage>>(
        find.byType(NewServiceOrderPage),
      );
      unawaited(
        Navigator.of(state.context).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('configurações')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Navigator.of(state.context).pop();
      await tester.pumpAndSettle();

      expect(templateCalls, 2);
      expect(find.text('Tela quebrada'), findsOneWidget);
      expect(notifyCheckbox().onChanged, isNull);
    },
  );
}

// ---------------------------------------------------------------------------
// WORKS-93: voltar, descarte, saída, teclado e estouro (com GoRouter real).
// ---------------------------------------------------------------------------

const _newOrderBasePath = '/service-orders/new';
const _newOrderStep3Location =
    '$_newOrderBasePath?customerId=10&customerDeviceId=501&startAtOrderStep=true';

pageable.Page<T> _pageOf<T>(List<T> content) => pageable.Page<T>(
  content: content,
  last: true,
  totalPages: 1,
  totalElements: content.length,
  size: 20,
  number: 0,
  numberOfElements: content.length,
  first: true,
  empty: content.isEmpty,
);

FakeServiceOrderRepository _defaultOrderRepo() {
  final repo = FakeServiceOrderRepository();
  repo.onSearchAccessories = (_, _) async {
    return const Ok(
      AccessoriesResult(
        results: [AccessoryItem(id: 1, name: 'Carregador')],
        suggestions: [],
      ),
    );
  };
  repo.onGetStatistics = () async => Ok(makeDeviceStatistics());
  return repo;
}

Future<void> _pumpFlow(
  WidgetTester tester, {
  String location = _newOrderBasePath,
  Size surface = const Size(1920, 1080),
  TextScaler? textScaler,
  FakeServiceOrderRepository? orderRepo,
  int? matchedCustomerDeviceId,
  Future<void>? devicesReady,
}) async {
  configureDesktopTestViewport(tester, size: surface);
  final orders = orderRepo ?? _defaultOrderRepo();
  final devices = FakeCustomerDeviceRepository();
  devices.onListByCustomer = (customerId) async {
    if (devicesReady != null) await devicesReady;
    return Ok([
      buildCustomerDeviceSummary(id: 501, customerId: customerId),
      buildCustomerDeviceSummary(id: 502, customerId: customerId),
    ]);
  };
  devices.onLookupCustomers = (_, _, _) async => Ok(
    _pageOf([
      buildCustomerLookupItem(
        customerId: 10,
        matchedCustomerDeviceId: matchedCustomerDeviceId,
      ),
    ]),
  );
  final customers = FakeCustomerRepository();
  customers.onGetCustomer = (customerId) async =>
      Ok(makeCustomerModel(customerId: customerId));

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Column(
            children: [
              const Text('Tela anterior'),
              FilledButton(
                key: const ValueKey('abrirNovaOs'),
                onPressed: () => context.push(location),
                child: const Text('Abrir'),
              ),
            ],
          ),
        ),
      ),
      GoRoute(
        name: HomePage.route,
        path: '/inicio',
        builder: (_, _) => const Scaffold(body: Text('Tela inicial')),
      ),
      GoRoute(
        name: ServiceOrdersListPage.route,
        path: '/ordens',
        builder: (_, _) => const Scaffold(body: Text('Lista de ordens')),
      ),
      GoRoute(
        name: ServiceOrderDetailsPage.route,
        path: '/ordem/:id',
        builder: (_, state) =>
            Scaffold(body: Text('Detalhe ${state.pathParameters['id']}')),
      ),
      GoRoute(
        name: AllCustomersPage.route,
        path: '/clientes',
        builder: (_, _) => const Scaffold(body: Text('Lista de clientes')),
      ),
      GoRoute(
        path: _newOrderBasePath,
        builder: (_, state) => NewServiceOrderPage(
          customerId: NewServiceOrderPage.customerIdFrom(state.uri),
          customerDeviceId: NewServiceOrderPage.customerDeviceIdFrom(state.uri),
          originOrderId: NewServiceOrderPage.originOrderIdFrom(state.uri),
          startAtOrderStep: NewServiceOrderPage.startAtOrderStepFrom(state.uri),
        ),
      ),
    ],
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ServiceOrderRepository>.value(value: orders),
        Provider<WhatsAppSessionRepository>.value(
          value: FakeWhatsAppSessionRepository(),
        ),
        Provider<CustomerDeviceRepository>.value(value: devices),
        Provider<CustomerRepository>.value(value: customers),
        Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
        ChangeNotifierProvider(create: (_) => WsDrawerController()),
      ],
      child: MaterialApp.router(
        scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
        routerConfig: router,
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('abrirNovaOs')));
  await tester.pumpAndSettle();
}

/// Botão "voltar" do sistema (gesto ou botão físico do Android).
Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

String _fieldText(WidgetTester tester, String identifier) {
  final editable = tester.widget<EditableText>(
    find
        .descendant(
          of: find.bySemanticsIdentifier(identifier),
          matching: find.byType(EditableText),
        )
        .first,
  );
  return editable.controller.text;
}

Future<void> _searchCustomer(WidgetTester tester, String text) async {
  await tester.enterText(
    find.bySemanticsIdentifier('newOrder.customerSearch'),
    text,
  );
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pumpAndSettle();
}

Finder _discardTitle() => find.text('Descartar o que foi preenchido?');

/// Rola até o alvo antes de tocar: em telas estreitas ele pode ficar abaixo
/// da área visível, e o toque cairia em outro widget.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  // Centraliza o alvo: no topo ou no fim da área, a barra de navegação inferior
  // do WsScaffold cobre o toque em telas de 640 px.
  await Scrollable.ensureVisible(tester.element(finder.first), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void _leaveAndKeyboardGroups() {
  group('NewServiceOrderPage — voltar, descarte e saída (WORKS-93)', () {
    testWidgets('no passo 1 vazio, voltar sai da Nova OS sem perguntar', (
      tester,
    ) async {
      await _pumpFlow(tester);
      expect(
        find.bySemanticsIdentifier('newOrder.customerSearch'),
        findsOneWidget,
      );

      await _systemBack(tester);

      expect(find.text('Tela anterior'), findsOneWidget);
      expect(_discardTitle(), findsNothing);
    });

    testWidgets('texto só na busca não pede confirmação ao voltar', (
      tester,
    ) async {
      await _pumpFlow(tester);
      await _searchCustomer(tester, 'Mar');

      await _systemBack(tester);

      expect(_discardTitle(), findsNothing);
      expect(find.text('Tela anterior'), findsOneWidget);
    });

    testWidgets(
      'cadastro rápido com texto pede confirmação; Continuar editando mantém tudo',
      (tester) async {
        await _pumpFlow(tester);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.quickCustomerName'),
          'José Carlos',
        );

        await _systemBack(tester);

        expect(_discardTitle(), findsOneWidget);
        expect(
          find.text('Os dados digitados neste passo serão perdidos.'),
          findsOneWidget,
        );
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.discardDialog.keep'),
        );
        await tester.pumpAndSettle();

        expect(_discardTitle(), findsNothing);
        expect(find.text('Tela anterior'), findsNothing);
        expect(
          find.bySemanticsIdentifier('newOrder.quickCustomerName'),
          findsOneWidget,
        );
        expect(_fieldText(tester, 'newOrder.quickCustomerName'), 'José Carlos');
      },
    );

    testWidgets(
      'Descartar no cadastro de cliente volta à busca e reabre o formulário vazio',
      (tester) async {
        await _pumpFlow(tester);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.quickCustomerName'),
          'José Carlos',
        );

        await _systemBack(tester);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.discardDialog.discard'),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('newOrder.customerSearch'),
          findsOneWidget,
        );
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
        );
        await tester.pumpAndSettle();
        expect(_fieldText(tester, 'newOrder.quickCustomerName'), '');
      },
    );

    testWidgets('aberto pela ficha no passo 2, voltar sai da Nova OS', (
      tester,
    ) async {
      await _pumpFlow(tester, location: '$_newOrderBasePath?customerId=10');
      expect(find.bySemanticsIdentifier('newOrder.deviceStep'), findsOneWidget);

      await _systemBack(tester);

      expect(find.text('Tela anterior'), findsOneWidget);
    });

    testWidgets(
      'aberto no passo 3 pela ficha do aparelho, voltar sai da Nova OS',
      (tester) async {
        await _pumpFlow(tester, location: _newOrderStep3Location);
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsOneWidget,
        );

        await _systemBack(tester);

        expect(find.text('Tela anterior'), findsOneWidget);
      },
    );

    testWidgets(
      'aberto no passo 1: passo 3 volta ao 2, passo 2 volta ao 1 e o 1 sai',
      (tester) async {
        await _pumpFlow(tester);
        await _searchCustomer(tester, 'Mar');
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.customerCard.10'),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsOneWidget,
        );

        await _systemBack(tester);
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );

        await _systemBack(tester);
        expect(
          find.bySemanticsIdentifier('newOrder.customerSearch'),
          findsOneWidget,
        );

        await _systemBack(tester);
        expect(find.text('Tela anterior'), findsOneWidget);
      },
    );

    testWidgets(
      'aparelho novo com texto pede confirmação; Descartar volta à lista e reabre vazio',
      (tester) async {
        await _pumpFlow(tester, location: '$_newOrderBasePath?customerId=10');
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.openNewDeviceForm'),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.newDeviceSerial'),
          'MK-9',
        );

        await _systemBack(tester);
        expect(_discardTitle(), findsOneWidget);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.discardDialog.discard'),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('newOrder.newDeviceSerial'),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.openNewDeviceForm'),
        );
        await tester.pumpAndSettle();
        expect(_fieldText(tester, 'newOrder.newDeviceSerial'), '');
      },
    );

    testWidgets('aparelho novo sem texto fecha o formulário sem perguntar', (
      tester,
    ) async {
      await _pumpFlow(tester, location: '$_newOrderBasePath?customerId=10');
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.openNewDeviceForm'),
      );
      await tester.pumpAndSettle();

      await _systemBack(tester);

      expect(_discardTitle(), findsNothing);
      expect(
        find.bySemanticsIdentifier('newOrder.newDeviceSerial'),
        findsNothing,
      );
      expect(find.bySemanticsIdentifier('newOrder.deviceStep'), findsOneWidget);
    });

    testWidgets('clone intocado não pede confirmação ao voltar', (
      tester,
    ) async {
      await _pumpFlow(tester, location: '$_newOrderBasePath?customerId=10');
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.cloneDevice.AP-501'),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsIdentifier('newOrder.newDeviceSerial'),
        findsOneWidget,
      );

      await _systemBack(tester);

      expect(_discardTitle(), findsNothing);
      expect(
        find.bySemanticsIdentifier('newOrder.newDeviceSerial'),
        findsNothing,
      );
    });

    testWidgets(
      'aparelho confirmado não pede ao voltar do passo 3 para o 2, mas pede ao sair',
      (tester) async {
        await _pumpFlow(tester, location: '$_newOrderBasePath?customerId=10');
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.cloneDevice.AP-501'),
        );
        await tester.pumpAndSettle();
        // O aviso flutuante de clone sai sozinho antes de confirmar.
        await tester.pump(const Duration(seconds: 5));
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.newDeviceLabel'),
          'Fita azul',
        );
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.confirmNewDevice'),
        );
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsOneWidget,
        );

        await _systemBack(tester);
        expect(_discardTitle(), findsNothing);
        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );

        await _systemBack(tester);
        expect(_discardTitle(), findsOneWidget);
        expect(find.text('Os dados digitados serão perdidos.'), findsOneWidget);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.discardDialog.keep'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tela anterior'), findsNothing);
      },
    );

    testWidgets('Trocar cliente com aparelho novo digitado pede confirmação', (
      tester,
    ) async {
      await _pumpFlow(tester, location: '$_newOrderBasePath?customerId=10');
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.openNewDeviceForm'),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.bySemanticsIdentifier('newOrder.newDeviceSerial'),
        'MK-9',
      );

      await tester.tap(find.bySemanticsIdentifier('newOrder.backToStep1'));
      await tester.pumpAndSettle();
      expect(_discardTitle(), findsOneWidget);
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.discardDialog.discard'),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.customerSearch'),
        findsOneWidget,
      );
    });

    testWidgets(
      'seta da AppBar em 411 px volta do passo 3 ao 2 sem perguntar',
      (tester) async {
        await _pumpFlow(
          tester,
          location: '$_newOrderBasePath?customerId=10',
          surface: const Size(411, 891),
        );
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
        );
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Voltar'));
        await tester.pumpAndSettle();

        expect(_discardTitle(), findsNothing);
        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );
      },
    );

    testWidgets('"Voltar" do desktop em 1920 px volta do passo 3 ao 2', (
      tester,
    ) async {
      await _pumpFlow(tester, location: '$_newOrderBasePath?customerId=10');
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsIdentifier('newOrder.problemInput'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsIdentifier('navigation.back'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('newOrder.deviceStep'), findsOneWidget);
      expect(find.text('Tela anterior'), findsNothing);
    });

    testWidgets(
      'passo 3 com texto: voltar pede confirmação; Continuar mantém; Descartar vai ao passo 2',
      (tester) async {
        await _pumpFlow(tester, location: _newOrderStep3Location);
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          'Liga mas não carrega',
        );

        await tester.tap(
          find.bySemanticsIdentifier('newOrder.changeCustomerOrDevice'),
        );
        await tester.pumpAndSettle();
        expect(_discardTitle(), findsOneWidget);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.discardDialog.keep'),
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsOneWidget,
        );
        expect(
          _fieldText(tester, 'newOrder.problemInput'),
          'Liga mas não carrega',
        );

        await tester.tap(
          find.bySemanticsIdentifier('newOrder.changeCustomerOrDevice'),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.discardDialog.discard'),
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'tocar no passo atual não faz nada; passo 1 com texto pede confirmação',
      (tester) async {
        await _pumpFlow(tester, location: _newOrderStep3Location);
        await tester.tap(find.bySemanticsIdentifier('newOrder.step3'));
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsOneWidget,
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          'Riscos',
        );

        await tester.tap(find.bySemanticsIdentifier('newOrder.step1'));
        await tester.pumpAndSettle();
        expect(_discardTitle(), findsOneWidget);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.discardDialog.discard'),
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('newOrder.customerSearch'),
          findsOneWidget,
        );
      },
    );

    testWidgets('com o diálogo aberto, voltar fecha só o diálogo', (
      tester,
    ) async {
      await _pumpFlow(tester, location: _newOrderStep3Location);
      await tester.enterText(
        find.bySemanticsIdentifier('newOrder.problemInput'),
        'Riscos',
      );
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.changeCustomerOrDevice'),
      );
      await tester.pumpAndSettle();
      expect(_discardTitle(), findsOneWidget);

      await _systemBack(tester);

      expect(_discardTitle(), findsNothing);
      expect(
        find.bySemanticsIdentifier('newOrder.problemInput'),
        findsOneWidget,
      );
      expect(find.text('Tela anterior'), findsNothing);
    });

    testWidgets('com a lista de acessórios aberta, voltar fecha só a lista', (
      tester,
    ) async {
      await _pumpFlow(tester, location: _newOrderStep3Location);
      await tester.enterText(
        find.bySemanticsIdentifier('newOrder.accessoryCombobox'),
        'Car',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Carregador'), findsWidgets);

      await _systemBack(tester);

      expect(find.text('Carregador'), findsNothing);
      expect(
        find.bySemanticsIdentifier('newOrder.problemInput'),
        findsOneWidget,
      );
      expect(find.text('Tela anterior'), findsNothing);
    });

    testWidgets(
      'voltar durante o envio é ignorado e a tela assenta na resposta',
      (tester) async {
        final response = Completer<Result<ServiceOrder>>();
        final orderRepo = _defaultOrderRepo();
        orderRepo.onOpen = (_, _) => response.future;
        await _pumpFlow(
          tester,
          location: _newOrderStep3Location,
          orderRepo: orderRepo,
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          'Liga mas não carrega',
        );
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.submitOrderButton'),
        );

        await _systemBack(tester);

        expect(find.text('Tela anterior'), findsNothing);
        expect(_discardTitle(), findsNothing);

        response.complete(Ok(buildServiceOrder(id: 2002)));
        await tester.pumpAndSettle();
        expect(find.text('OS aberta com sucesso!'), findsOneWidget);
      },
    );

    final closeSuccessDialog = <String, Future<void> Function(WidgetTester)>{
      'voltar': _systemBack,
      'tocar fora': (tester) async {
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
      },
    };
    for (final entry in closeSuccessDialog.entries) {
      testWidgets(
        'com a OS criada, ${entry.key} abre a OS e não o formulário',
        (tester) async {
          final orderRepo = _defaultOrderRepo();
          orderRepo.onOpen = (_, _) async => Ok(buildServiceOrder(id: 2002));
          await _pumpFlow(
            tester,
            location: _newOrderStep3Location,
            orderRepo: orderRepo,
          );
          await tester.enterText(
            find.bySemanticsIdentifier('newOrder.problemInput'),
            'Liga mas não carrega',
          );
          await _tapVisible(
            tester,
            find.bySemanticsIdentifier('newOrder.submitOrderButton'),
          );
          expect(find.text('OS aberta com sucesso!'), findsOneWidget);

          await entry.value(tester);

          expect(find.text('OS aberta com sucesso!'), findsNothing);
          expect(find.text('Detalhe 2002'), findsOneWidget);

          await _systemBack(tester);
          expect(find.text('Tela anterior'), findsOneWidget);
        },
      );
    }

    testWidgets('cada passo abre no topo mesmo com o anterior rolado', (
      tester,
    ) async {
      await _pumpFlow(
        tester,
        location: '$_newOrderBasePath?customerId=10',
        // Altura reduzida garante overflow vertical do passo 2 mesmo quando
        // testes anteriores no bundle carregam fontes reais (mais estreitas
        // que Ahem), mantendo o scroll determinístico.
        surface: const Size(411, 480),
      );
      double offset(String identifier) => Scrollable.of(
        tester.element(find.bySemanticsIdentifier(identifier)),
      ).position.pixels;
      final select = find
          .bySemanticsIdentifier(RegExp(r'^newOrder\.selectDevice\.'))
          .last;
      await Scrollable.ensureVisible(tester.element(select), alignment: 0.5);
      await tester.pumpAndSettle();
      expect(offset('newOrder.deviceStep'), greaterThan(0));

      await tester.tap(select);
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.problemInput'),
        findsOneWidget,
      );
      expect(offset('newOrder.problemInput'), 0);
    });

    testWidgets(
      'no celular a Nova OS é tela interna: sem barra inferior de abas',
      (tester) async {
        await _pumpFlow(
          tester,
          location: _newOrderStep3Location,
          surface: const Size(411, 891),
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          'Riscos',
        );

        expect(find.byType(NavigationBar), findsNothing);
        expect(find.bySemanticsIdentifier('drawer.home'), findsNothing);
        expect(find.text('Início'), findsNothing);
        expect(find.text('Ordens'), findsNothing);
        expect(find.text('Clientes'), findsNothing);
        expect(find.text('Mais'), findsNothing);
        expect(find.bySemanticsIdentifier('navigation.back'), findsOneWidget);
      },
    );
  });

  group('NewServiceOrderPage — passo 3 sem aparelho e saída (revisão WORKS-93)', () {
    testWidgets(
      'com o formulário de aparelho novo aberto, o passo 3 fica indisponível e tocar nele não pergunta nada',
      (tester) async {
        await _pumpFlow(tester, location: '$_newOrderBasePath?customerId=10');
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.openNewDeviceForm'),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.newDeviceSerial'),
          'MK-9',
        );

        await tester.tap(find.bySemanticsIdentifier('newOrder.step3'));
        await tester.pumpAndSettle();

        expect(_discardTitle(), findsNothing);
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsNothing,
        );
        expect(_fieldText(tester, 'newOrder.newDeviceSerial'), 'MK-9');
      },
    );

    testWidgets(
      'rascunho em branco e clone não confirmado não liberam o passo 3',
      (tester) async {
        await _pumpFlow(tester, location: '$_newOrderBasePath?customerId=10');
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.openNewDeviceForm'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsIdentifier('newOrder.step3'));
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsNothing,
        );

        await _pumpFlow(tester, location: '$_newOrderBasePath?customerId=10');
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.cloneDevice.AP-501'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsIdentifier('newOrder.step3'));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'carga lenta não pré-seleciona o aparelho da busca sobre o cadastro de um novo',
      (tester) async {
        final devicesReady = Completer<void>();
        await _pumpFlow(
          tester,
          matchedCustomerDeviceId: 501,
          devicesReady: devicesReady.future,
        );
        await _searchCustomer(tester, 'AP-501');
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.customerCard.10'),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.openNewDeviceForm'),
        );
        await tester.pumpAndSettle();

        devicesReady.complete();
        await tester.pumpAndSettle();
        await _systemBack(tester);
        await tester.tap(find.bySemanticsIdentifier('newOrder.step3'));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsNothing,
          reason: 'nenhum aparelho foi escolhido pelo usuário',
        );
      },
    );

    testWidgets(
      'aparelho novo confirmado, depois um existente: sair não pede confirmação',
      (tester) async {
        await _pumpFlow(tester, location: '$_newOrderBasePath?customerId=10');
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.cloneDevice.AP-501'),
        );
        await tester.pumpAndSettle();
        // O aviso flutuante de clone sai sozinho antes de confirmar.
        await tester.pump(const Duration(seconds: 5));
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.newDeviceLabel'),
          'Fita azul',
        );
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.confirmNewDevice'),
        );
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsOneWidget,
        );

        await tester.tap(find.bySemanticsIdentifier('newOrder.step2'));
        await tester.pumpAndSettle();
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
        );
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsOneWidget,
        );

        await _systemBack(tester);
        expect(_discardTitle(), findsNothing);
        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );

        await _systemBack(tester);
        expect(_discardTitle(), findsNothing);
        expect(find.text('Tela anterior'), findsOneWidget);
      },
    );
  });

  group('NewServiceOrderPage — teclado com a busca (WORKS-93)', () {
    for (final size in const [Size(411, 891), Size(360, 640)]) {
      testWidgets(
        'com teclado aberto, o primeiro resultado fica acima dele em ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          await _pumpFlow(tester, surface: size);
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          addTearDown(tester.view.resetViewInsets);

          await tester.tap(
            find.bySemanticsIdentifier('newOrder.customerSearch'),
          );
          await tester.pumpAndSettle();
          await _searchCustomer(tester, 'Mar');

          final result = find.bySemanticsIdentifier('newOrder.customerCard.10');
          expect(result, findsOneWidget);
          expect(
            tester.getRect(result).bottom,
            lessThanOrEqualTo(size.height - 300),
          );
        },
      );
    }

    testWidgets(
      'fora do passo 1, a busca focada não reserva espaço extra com teclado aberto',
      (tester) async {
        await _pumpFlow(tester, surface: const Size(411, 891));
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);

        await tester.tap(find.bySemanticsIdentifier('newOrder.customerSearch'));
        await tester.pumpAndSettle();
        await _searchCustomer(tester, 'Mar');
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.customerCard.10'),
        );

        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate((w) => w is SizedBox && w.height == 260),
          findsNothing,
        );
      },
    );
  });

  group('NewServiceOrderPage — estouro de layout (WORKS-93)', () {
    for (final size in const [Size(360, 640), Size(411, 891)]) {
      for (final scale in const [1.0, 1.25]) {
        testWidgets(
          'sem estouro em ${size.width.toInt()} px com fonte ${scale}x nos três passos e no diálogo',
          (tester) async {
            final textScaler = TextScaler.linear(scale);
            await _pumpFlow(tester, surface: size, textScaler: textScaler);
            await _tapVisible(
              tester,
              find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
            );

            await _pumpFlow(
              tester,
              location: '$_newOrderBasePath?customerId=10',
              surface: size,
              textScaler: textScaler,
            );
            expect(
              find.bySemanticsIdentifier('newOrder.deviceStep'),
              findsOneWidget,
            );

            await _pumpFlow(
              tester,
              location: _newOrderStep3Location,
              surface: size,
              textScaler: textScaler,
            );
            await _tapVisible(
              tester,
              find.bySemanticsIdentifier('newOrder.problemInput'),
            );
            await tester.enterText(
              find.bySemanticsIdentifier('newOrder.problemInput'),
              'Liga mas não carrega',
            );
            await _tapVisible(
              tester,
              find.bySemanticsIdentifier('newOrder.changeCustomerOrDevice'),
            );
            expect(_discardTitle(), findsOneWidget);
          },
        );
      }
    }
  });
  group('NewServiceOrderPage — contrato de payload e formulário (WORKS-129)', () {
    late FakeServiceOrderRepository orderRepo;
    late FakeCustomerRepository customerRepo;
    late FakeCustomerDeviceRepository deviceRepo;
    late List<CreateServiceOrderInput> sent;

    Future<void> pumpStep3(
      WidgetTester tester, {
      bool templateEnabled = true,
      int? originOrderId,
      Size surface = const Size(1280, 900),
    }) async {
      configureDesktopTestViewport(tester, size: surface);
      orderRepo = FakeServiceOrderRepository();
      orderRepo.onSearchAccessories = (_, _) async =>
          const Ok(AccessoriesResult(results: [], suggestions: []));
      orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      orderRepo.onGetNotificationTemplate = (key) async =>
          Ok(buildNotificationTemplate(key: key, enabled: templateEnabled));
      orderRepo.onOpen = (input, _) async {
        sent.add(input);
        return Ok(buildServiceOrder(id: 2002));
      };
      deviceRepo = FakeCustomerDeviceRepository()
        ..onListByCustomer = (customerId) async =>
            Ok([buildCustomerDeviceSummary(id: 501, customerId: customerId)]);
      customerRepo = FakeCustomerRepository()
        ..onGetCustomer = (customerId) async => Ok(
          makeCustomerModel(
            customerId: customerId,
            phones: [
              PhoneModel(idCellphone: 1, number: '11999990000', main: true),
              PhoneModel(
                idCellphone: 2,
                number: '11988887777',
                main: false,
                name: 'Esposa',
              ),
            ],
          ),
        );
      if (originOrderId != null) {
        orderRepo.onGetById = (id) async => Ok(
          buildServiceOrder(
            id: id,
            status: StatusEnum.delivered,
            departureDate: DateTime.now().subtract(const Duration(days: 10)),
            warrantyDays: 90,
          ),
        );
      }
      sent = [];
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<WhatsAppSessionRepository>.value(
              value: FakeWhatsAppSessionRepository(),
            ),
            Provider<CustomerDeviceRepository>.value(value: deviceRepo),
            Provider<CustomerRepository>.value(value: customerRepo),
            Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: MaterialApp(
            scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
            home: NewServiceOrderPage(
              customerId: 10,
              customerDeviceId: 501,
              originOrderId: originOrderId,
              startAtOrderStep: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> submitWithProblem(WidgetTester tester, String problem) async {
      await tester.enterText(
        find.bySemanticsIdentifier('newOrder.problemInput'),
        problem,
      );
      await tester.pump();
      await _tapVisible(
        tester,
        find.bySemanticsIdentifier('newOrder.submitOrderButton'),
      );
      expect(sent, hasLength(1));
      await tester.pump(const Duration(seconds: 5));
    }

    testWidgets(
      'payload sem urgência e sem WhatsApp mantém exatamente o contrato atual',
      (tester) async {
        await pumpStep3(tester, templateEnabled: false);

        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.inspectionFeeInput'),
          '3500',
        );
        await tester.pump();
        await submitWithProblem(tester, 'Tela trincada');

        expect(sent.single.toJson(), {
          'customerDeviceId': 501,
          'problem': 'Tela trincada',
          'budgetFee': 35.0,
          'urgency': false,
          'revision': false,
          'warrantyDays': 90,
        });
      },
    );

    testWidgets(
      'seletor Urgente altera só urgency e o WhatsApp envia notifyCustomer/telefone',
      (tester) async {
        await pumpStep3(tester);

        await tester.tap(
          find.bySemanticsIdentifier('newOrder.urgencySwitch.urgent'),
        );
        await tester.pump();
        await tester.ensureVisible(
          find.bySemanticsIdentifier('newOrder.notifyPhone'),
        );
        await tester.tap(find.bySemanticsIdentifier('newOrder.notifyPhone'));
        await tester.pumpAndSettle();
        final option = find
            .bySemanticsIdentifier('newOrder.notifyPhone.2')
            .last;
        await tester.tap(
          find.descendant(of: option, matching: find.byType(Text)).first,
        );
        await tester.pumpAndSettle();

        await submitWithProblem(tester, 'Não liga');

        expect(sent.single.toJson(), {
          'customerDeviceId': 501,
          'problem': 'Não liga',
          'urgency': true,
          'revision': false,
          'warrantyDays': 90,
          'notifyCustomer': true,
          'notifyPhoneId': 2,
        });
      },
    );

    testWidgets(
      'revisão trava a taxa mesmo após digitar valor e envia origem no payload',
      (tester) async {
        await pumpStep3(tester, originOrderId: 1001);

        expect(
          find.bySemanticsIdentifier('newOrder.inspectionFeeBlockedInput'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.inspectionFeeInput'),
          findsNothing,
        );
        final revisionSwitch = find.descendant(
          of: find.bySemanticsIdentifier('newOrder.revisionSwitch'),
          matching: find.byType(Switch),
        );
        expect(tester.widget<Switch>(revisionSwitch).value, isTrue);

        // Desmarca, digita uma taxa e marca de novo: a taxa volta a travar.
        await tester.ensureVisible(revisionSwitch);
        await tester.pumpAndSettle();
        await tester.tap(revisionSwitch);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.inspectionFeeInput'),
          '5000',
        );
        await tester.pump();
        expect(
          _fieldText(
            tester,
            'newOrder.inspectionFeeInput',
          ).replaceAll('\u00A0', ' '),
          'R\$ 50,00',
        );

        await tester.ensureVisible(revisionSwitch);
        await tester.pumpAndSettle();
        await tester.tap(revisionSwitch);
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('newOrder.inspectionFeeBlockedInput'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.inspectionFeeInput'),
          findsNothing,
        );

        await submitWithProblem(tester, 'Voltou a desligar');

        expect(sent.single.toJson(), {
          'customerDeviceId': 501,
          'problem': 'Voltou a desligar',
          'urgency': false,
          'revision': true,
          'originOrderId': 1001,
          'warrantyDays': 90,
          'notifyCustomer': true,
          'notifyPhoneId': 1,
        });
      },
    );

    testWidgets(
      'fechar e reabrir "Novo cliente" preserva tudo o que foi digitado',
      (tester) async {
        await _pumpFlow(tester);

        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.quickCustomerName'),
          'Maria das Dores',
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.quickCustomerPhone'),
          '(11) 98888-7777',
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.quickCustomerDoc'),
          '529.982.247-25',
        );
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.quickCustomerGender'),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.quickCustomerGender.Feminino'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsIdentifier('secondaryPhone.add'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.bySemanticsIdentifier('secondaryPhone.0.name'),
          'Comercial',
        );
        await tester.enterText(
          find.bySemanticsIdentifier('secondaryPhone.0.number'),
          '(11) 96666-0001',
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.quickCustomerNotes'),
          'Só retira à tarde',
        );
        await tester.pump();

        await tester.ensureVisible(
          find.bySemanticsIdentifier('newOrder.quickCustomerCancel'),
        );
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.quickCustomerCancel'),
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('newOrder.quickCustomerName'),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.customerSearch'),
          findsOneWidget,
        );

        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
        );
        expect(
          _fieldText(tester, 'newOrder.quickCustomerName'),
          'Maria das Dores',
        );
        expect(
          _fieldText(tester, 'newOrder.quickCustomerPhone'),
          '(11) 98888-7777',
        );
        expect(
          _fieldText(tester, 'newOrder.quickCustomerDoc'),
          '529.982.247-25',
        );
        expect(find.text('Feminino'), findsOneWidget);
        expect(_fieldText(tester, 'secondaryPhone.0.name'), 'Comercial');
        expect(
          _fieldText(tester, 'secondaryPhone.0.number'),
          '(11) 96666-0001',
        );
        expect(
          _fieldText(tester, 'newOrder.quickCustomerNotes'),
          'Só retira à tarde',
        );

        // Fechar pelo próprio botão "Novo cliente" também preserva o rascunho.
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
        );
        expect(
          find.bySemanticsIdentifier('newOrder.quickCustomerName'),
          findsNothing,
        );
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
        );
        expect(
          _fieldText(tester, 'newOrder.quickCustomerName'),
          'Maria das Dores',
        );
      },
    );

    for (final size in const [Size(1280, 900), Size(390, 844)]) {
      for (final scale in const [1.0, 1.25]) {
        testWidgets(
          'sem estouro em ${size.width.toInt()}x${size.height.toInt()} com fonte ${scale}x (WORKS-129)',
          (tester) async {
            final textScaler = TextScaler.linear(scale);
            await _pumpFlow(tester, surface: size, textScaler: textScaler);
            await _tapVisible(
              tester,
              find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
            );

            await _pumpFlow(
              tester,
              location: '$_newOrderBasePath?customerId=10',
              surface: size,
              textScaler: textScaler,
            );
            await _tapVisible(
              tester,
              find.bySemanticsIdentifier('newOrder.openNewDeviceForm'),
            );
            expect(
              find.bySemanticsIdentifier('newOrder.newDeviceSerial'),
              findsOneWidget,
            );

            await _pumpFlow(
              tester,
              location: _newOrderStep3Location,
              surface: size,
              textScaler: textScaler,
            );
            await tester.ensureVisible(
              find.bySemanticsIdentifier('newOrder.problemInput'),
            );
            await tester.enterText(
              find.bySemanticsIdentifier('newOrder.problemInput'),
              'Liga mas não carrega',
            );
            await _tapVisible(
              tester,
              find.bySemanticsIdentifier('newOrder.changeCustomerOrDevice'),
            );
            expect(_discardTitle(), findsOneWidget);
          },
        );
      }
    }
  });
}

// ---------------------------------------------------------------------------
// WORKS-137: Nova OS mobile (N1a/N1b/N1c) — indicador de 1 linha, cards em
// largura total, bottom sheets no lugar dos diálogos, teclado e fonte 1.3x.
// ---------------------------------------------------------------------------
void _mobileGroups() {
  group('NewServiceOrderPage — mobile (WORKS-137)', () {
    Future<void> pumpMobile(
      WidgetTester tester, {
      String location = _newOrderBasePath,
      TextScaler? textScaler,
      FakeServiceOrderRepository? orderRepo,
    }) => _pumpFlow(
      tester,
      location: location,
      surface: const Size(390, 844),
      textScaler: textScaler,
      orderRepo: orderRepo,
    );

    testWidgets('"Abrir OS" fica acima da barra de navegação do Android', (
      tester,
    ) async {
      simulateAndroidNavigationBar(tester);
      await pumpMobile(tester, location: _newOrderStep3Location);

      final scroll = find.byKey(const ValueKey('newOrder.scroll.3'));
      await tester.drag(scroll, const Offset(0, -5000));
      await tester.pumpAndSettle();

      expect(tester.getRect(scroll).bottom, 844 - 48);
      expect(
        tester
            .getRect(find.bySemanticsIdentifier('newOrder.submitOrderButton'))
            .bottom,
        lessThanOrEqualTo(844 - 48),
      );
    });

    testWidgets(
      'três passos em 390px: sem título grande, indicador em uma linha e sem Voltar no passo 3',
      (tester) async {
        await pumpMobile(tester);

        expect(find.text('Nova Ordem de Serviço'), findsNothing);
        expect(
          find.textContaining('Busque o cliente, aparelho ou OS anterior'),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.customerSearch'),
          findsOneWidget,
        );
        for (final id in [
          'newOrder.step1',
          'newOrder.step2',
          'newOrder.step3',
        ]) {
          expect(find.bySemanticsIdentifier(id), findsOneWidget, reason: id);
        }
        final step1Center = tester.getCenter(
          find.bySemanticsIdentifier('newOrder.step1'),
        );
        final step2Center = tester.getCenter(
          find.bySemanticsIdentifier('newOrder.step2'),
        );
        final step3Center = tester.getCenter(
          find.bySemanticsIdentifier('newOrder.step3'),
        );
        expect(step2Center.dy, closeTo(step1Center.dy, 1));
        expect(step3Center.dy, closeTo(step1Center.dy, 1));
        expect(step1Center.dx, lessThan(step2Center.dx));
        expect(step2Center.dx, lessThan(step3Center.dx));

        await _searchCustomer(tester, 'Mar');
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.customerCard.10'),
        );
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.bySemanticsIdentifier('newOrder.step1'),
            matching: find.byIcon(Symbols.check),
          ),
          findsOneWidget,
        );
        // Cards de aparelho em largura total (390 - 2×16 de margem).
        final cardRect = tester.getRect(
          find.bySemanticsIdentifier('newOrder.deviceCard.AP-501'),
        );
        expect(cardRect.width, closeTo(358, 0.5));
        expect(cardRect.left, closeTo(16, 0.5));

        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.selectDevice.AP-501'),
        );
        expect(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.backToStep2'),
          findsNothing,
        );
        // O botão fica no fim do formulário, dentro da rolagem.
        expect(
          find.ancestor(
            of: find.bySemanticsIdentifier('newOrder.submitOrderButton'),
            matching: find.byType(SingleChildScrollView),
          ),
          findsWidgets,
        );
        expect(
          find.descendant(
            of: find.bySemanticsIdentifier('newOrder.step2'),
            matching: find.byIcon(Symbols.check),
          ),
          findsOneWidget,
        );

        // Passo concluído é tocável: Passo 2 volta do 3 para o 2.
        await _tapVisible(tester, find.bySemanticsIdentifier('newOrder.step2'));
        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );

        // Passo concluído 1 leva de volta à busca de cliente.
        await tester.tap(find.bySemanticsIdentifier('newOrder.step1'));
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('newOrder.customerSearch'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'diálogo de descarte vira bottom sheet e mantém Continuar/Descartar',
      (tester) async {
        await pumpMobile(tester);
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.quickCustomerName'),
          'José Carlos',
        );
        await tester.pump();

        await _systemBack(tester);

        expect(_discardTitle(), findsOneWidget);
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        expect(
          find.text('Os dados digitados neste passo serão perdidos.'),
          findsOneWidget,
        );
        final sheetRect = tester.getRect(find.byType(BottomSheet));
        expect(sheetRect.width, closeTo(390, 0.5));
        expect(sheetRect.bottom, closeTo(844, 0.5));

        await tester.tap(
          find.bySemanticsIdentifier('newOrder.discardDialog.keep'),
        );
        await tester.pumpAndSettle();
        expect(_discardTitle(), findsNothing);
        expect(find.byType(BottomSheet), findsNothing);
        expect(_fieldText(tester, 'newOrder.quickCustomerName'), 'José Carlos');

        await _systemBack(tester);
        expect(find.byType(BottomSheet), findsOneWidget);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.discardDialog.discard'),
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('newOrder.customerSearch'),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
        );
        expect(_fieldText(tester, 'newOrder.quickCustomerName'), '');
      },
    );

    testWidgets(
      '"OS aberta com sucesso!" vira bottom sheet com resumo e ações',
      (tester) async {
        final orderRepo = _defaultOrderRepo();
        orderRepo.onOpen = (_, _) async => Ok(buildServiceOrder(id: 2002));
        await pumpMobile(
          tester,
          location: _newOrderStep3Location,
          orderRepo: orderRepo,
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          'Não liga',
        );
        await tester.pump();
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.submitOrderButton'),
        );

        expect(find.text('OS aberta com sucesso!'), findsOneWidget);
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        expect(
          find.bySemanticsIdentifier('newOrder.dialogSummary'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.dialogResetOrder'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.dialogOpenOrder'),
          findsOneWidget,
        );
        expect(find.textContaining('Registro OS-2002'), findsOneWidget);

        await tester.tap(
          find.bySemanticsIdentifier('newOrder.dialogOpenOrder'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Detalhe 2002'), findsOneWidget);
        expect(find.text('OS aberta com sucesso!'), findsNothing);
      },
    );

    testWidgets('"Marcar como revisão fora da garantia" vira bottom sheet', (
      tester,
    ) async {
      final orderRepo = _defaultOrderRepo();
      orderRepo.onGetById = (id) async => Ok(
        buildServiceOrder(
          id: id,
          status: StatusEnum.delivered,
          departureDate: DateTime.now().subtract(const Duration(days: 200)),
          warrantyDays: 30,
        ),
      );
      await pumpMobile(
        tester,
        location:
            '$_newOrderBasePath?customerId=10&customerDeviceId=501&originOrderId=1001&startAtOrderStep=true',
        orderRepo: orderRepo,
      );

      expect(
        find.bySemanticsIdentifier('newOrder.inspectionFeeInput'),
        findsOneWidget,
      );
      final revisionSwitch = find.descendant(
        of: find.bySemanticsIdentifier('newOrder.revisionSwitch'),
        matching: find.byType(Switch),
      );
      await _tapVisible(tester, revisionSwitch);
      expect(find.text('Marcar como revisão fora da garantia'), findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(
        find.bySemanticsIdentifier('newOrder.revisionExpiredDialog.cancel'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('newOrder.revisionExpiredDialog.confirm'),
        findsOneWidget,
      );

      await tester.tap(
        find.bySemanticsIdentifier('newOrder.revisionExpiredDialog.cancel'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.widget<Switch>(revisionSwitch).value, isFalse);

      await _tapVisible(tester, revisionSwitch);
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.revisionExpiredDialog.confirm'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find.bySemanticsIdentifier('newOrder.inspectionFeeBlockedInput'),
        findsOneWidget,
      );
      expect(find.text('Taxa de Orçamento'), findsOneWidget);
      expect(find.text('Taxa de Orçamento (opcional)'), findsNothing);
    });

    testWidgets(
      'com teclado aberto (viewInsets 300), resultado da busca fica acima dele em 390x844',
      (tester) async {
        await pumpMobile(tester);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);

        await tester.tap(find.bySemanticsIdentifier('newOrder.customerSearch'));
        await tester.pumpAndSettle();
        await _searchCustomer(tester, 'Mar');

        final result = find.bySemanticsIdentifier('newOrder.customerCard.10');
        expect(result, findsOneWidget);
        expect(tester.getRect(result).bottom, lessThanOrEqualTo(844 - 300));
      },
    );

    Future<void> expectRevealed(
      WidgetTester tester,
      String identifier,
      int step,
    ) async {
      final field = find.bySemanticsIdentifier(identifier);
      await _tapVisible(tester, field);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      final scroll = find.byKey(ValueKey('newOrder.scroll.$step'));
      expect(
        tester.getTopLeft(field).dy - tester.getTopLeft(scroll).dy,
        inInclusiveRange(0, 40),
        reason: identifier,
      );

      tester.view.resetViewInsets();
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
    }

    testWidgets('campos de busca do aparelho sobem ao topo com o teclado', (
      tester,
    ) async {
      addTearDown(tester.view.resetViewInsets);
      await pumpMobile(tester, location: '$_newOrderBasePath?customerId=10');
      await _tapVisible(
        tester,
        find.bySemanticsIdentifier('newOrder.openNewDeviceForm'),
      );

      await expectRevealed(tester, 'newOrder.newDeviceType', 2);
      await expectRevealed(tester, 'newOrder.newDeviceColors', 2);
    });

    testWidgets('busca de acessórios sobe ao topo com o teclado', (
      tester,
    ) async {
      addTearDown(tester.view.resetViewInsets);
      await pumpMobile(tester, location: _newOrderStep3Location);

      await expectRevealed(tester, 'newOrder.accessoryCombobox', 3);
    });

    testWidgets(
      'fonte 1.3x em 390x844: três passos, cadastro rápido com CNPJ e bottom sheets sem overflow',
      (tester) async {
        const textScaler = TextScaler.linear(1.3);
        await pumpMobile(tester, textScaler: textScaler);
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.quickCustomerDoc'),
          '11.222.333/0001-81',
        );
        await tester.pump();
        expect(find.text('Não se aplica a CNPJ'), findsOneWidget);
        expect(
          find.descendant(
            of: find.bySemanticsIdentifier('newOrder.quickCustomerGender'),
            matching: find.text('Não se aplica a CNPJ'),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Bottom sheet de descarte em 1.3x.
        await _systemBack(tester);
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.discardDialog.keep'),
        );
        await tester.pumpAndSettle();

        // Passo 2 (cards + cadastro de aparelho) em 1.3x.
        await pumpMobile(
          tester,
          location: '$_newOrderBasePath?customerId=10',
          textScaler: textScaler,
        );
        expect(
          find.bySemanticsIdentifier('newOrder.deviceStep'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.openNewDeviceForm'),
        );
        expect(
          find.bySemanticsIdentifier('newOrder.newDeviceSerial'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Passo 3 + bottom sheet de sucesso em 1.3x.
        final orderRepo = _defaultOrderRepo();
        orderRepo.onOpen = (_, _) async => Ok(buildServiceOrder(id: 2002));
        await pumpMobile(
          tester,
          location: _newOrderStep3Location,
          textScaler: textScaler,
          orderRepo: orderRepo,
        );
        await tester.ensureVisible(
          find.bySemanticsIdentifier('newOrder.problemInput'),
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.problemInput'),
          'Liga mas não carrega',
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.submitOrderButton'),
        );
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(
          find.bySemanticsIdentifier('newOrder.dialogResetOrder'),
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('newOrder.customerSearch'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'desktop (>= 800px) mantém o título e os diálogos em vez das bottom sheets',
      (tester) async {
        await _pumpFlow(tester);
        expect(find.text('Nova Ordem de Serviço'), findsOneWidget);
        await _tapVisible(
          tester,
          find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
        );
        await tester.enterText(
          find.bySemanticsIdentifier('newOrder.quickCustomerName'),
          'José Carlos',
        );
        await tester.pump();
        await _systemBack(tester);
        expect(_discardTitle(), findsOneWidget);
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);
      },
    );
  });
}
