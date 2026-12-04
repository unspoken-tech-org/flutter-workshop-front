import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer_device/input_customer_contact.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/technician/technician.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../../support/fixtures/device_statistics_fixture.dart';
import '../../../support/fixtures/service_order_fixture.dart';
import '../../../support/fixtures/whatsapp_session_fixture.dart';
import '../../../support/widget_test_harness.dart';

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
      orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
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
            Provider<WhatsAppSessionRepository>.value(
              value: FakeWhatsAppSessionRepository(),
            ),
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

  testWidgets(
    'orderDetails.editAccessories abre o diálogo com o catálogo da OS',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1080));

      final orderRepo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async => const Ok(
          AccessoriesResult(
            results: [AccessoryItem(id: 1, name: 'Carregador')],
            suggestions: [],
          ),
        );
      orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      orderRepo.onGetById = (_) async => Ok(
        buildServiceOrder(
          id: 1001,
          accessories: const [ServiceOrderAccessory(id: 7, name: 'cabo')],
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<WhatsAppSessionRepository>.value(
              value: FakeWhatsAppSessionRepository(),
            ),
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

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.editAccessories'),
      );
      await tester.pumpAndSettle();

      // Antes da correção o `read` do Provider abaixo do `show` lançava
      // `ProviderNotFoundException` e nenhum diálogo aparecia.
      expect(find.text('Editar acessórios'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('orderDetails.accessoriesDialog.search'),
        findsOneWidget,
      );
      // O catálogo veio por parâmetro: o item aparece como sugestão rápida.
      expect(find.text('Carregador'), findsOneWidget);
      // Chip do acessório selecionado com a inicial maiúscula ('cabo' salvo):
      // um no diálogo e o do cabeçalho da OS atrás dele.
      expect(find.text('Cabo'), findsNWidgets(2));
      expect(find.text('cabo'), findsNothing);
    },
  );

  group('ClosedOrderBanner abre a Nova OS com a origem da OS entregue (A13)', () {
    Future<Uri?> openNewOrderFromDelivered(
      WidgetTester tester, {
      required bool withinWarranty,
    }) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1080));
      final departure = withinWarranty
          ? DateTime.now().subtract(const Duration(days: 10))
          : DateTime.now().subtract(const Duration(days: 200));

      final orderRepo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      orderRepo.onGetById = (_) async => Ok(
        buildServiceOrder(
          id: 1001,
          status: StatusEnum.delivered,
          departureDate: departure,
          warrantyDays: 90,
        ),
      );

      Uri? navigatedUri;
      final router = GoRouter(
        initialLocation: '/service-orders/1001',
        routes: [
          GoRoute(
            path: '/service-orders/new',
            name: NewServiceOrderPage.route,
            builder: (context, state) {
              navigatedUri = state.uri;
              return Scaffold(body: Text(state.uri.toString()));
            },
          ),
          GoRoute(
            path: '/service-orders/:id',
            builder: (context, state) => ServiceOrderDetailsPage(
              orderId: int.parse(state.pathParameters['id']!),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<WhatsAppSessionRepository>.value(
              value: FakeWhatsAppSessionRepository(),
            ),
            Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
            Provider<CustomerDeviceRepository>.value(
              value: FakeCustomerDeviceRepository(),
            ),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsIdentifier('orderDetails.openNewOrder'));
      await tester.pumpAndSettle();
      return navigatedUri;
    }

    testWidgets('dentro da garantia envia cliente, aparelho e OS de origem', (
      tester,
    ) async {
      final uri = await openNewOrderFromDelivered(tester, withinWarranty: true);

      expect(
        uri.toString(),
        '/service-orders/new?customerId=10&customerDeviceId=501&originOrderId=1001',
      );
    });

    testWidgets('fora da garantia envia cliente e aparelho, sem origem', (
      tester,
    ) async {
      final uri = await openNewOrderFromDelivered(
        tester,
        withinWarranty: false,
      );

      expect(
        uri.toString(),
        '/service-orders/new?customerId=10&customerDeviceId=501',
      );
    });
  });

  testWidgets(
    'wa.me no cabeçalho abre o contato pré-preenchido e envia o phoneId',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1080));

      final created = <InputCustomerContact>[];
      final orderRepo = FakeServiceOrderRepository();
      orderRepo.onSearchAccessories = (_, _) async =>
          const Ok(AccessoriesResult(results: [], suggestions: []));
      orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      orderRepo.onCreateContact = (contact) async {
        created.add(contact);
        return const Ok(null);
      };
      orderRepo.onGetById = (_) async => Ok(
        buildServiceOrder(
          id: 1001,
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

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<WhatsAppSessionRepository>.value(
              value: FakeWhatsAppSessionRepository(),
            ),
            Provider<CatalogRepository>.value(
              value: FakeCatalogRepository(
                techniciansResult: Ok([
                  Technician(id: 1, name: 'Carlos', number: '11999990000'),
                ]),
              ),
            ),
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

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.phones.toggle'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsIdentifier('orderDetails.whatsapp.2'));
      await tester.pumpAndSettle();

      // Registro assistido: canal Mensagem, telefone clicado e data de hoje.
      expect(find.text('Registrar contato'), findsWidgets);
      expect(find.text('Mensagem'), findsOneWidget);
      expect(find.text('Trabalho'), findsOneWidget);
      expect(find.text(BrFormat.date(DateTime.now())), findsOneWidget);

      await tester.enterText(
        find.bySemanticsIdentifier('orderDetails.contactDialog.conversation'),
        'Contato iniciado pelo atalho de WhatsApp',
      );
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.contactDialog.save'),
      );
      await tester.pumpAndSettle();

      expect(created, hasLength(1));
      expect(created.single.contactType, ContactType.mensagem.name);
      expect(created.single.phoneId, 2);
      expect(created.single.phoneNumber, '(11) 3333-4444');
    },
  );

  group('transição para PRONTO com mensagem automática (WORKS-16)', () {
    Future<FakeServiceOrderRepository> pumpDetails(
      WidgetTester tester, {
      required bool templateEnabled,
      Future<void>? templateGate,
    }) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1080));
      final orderRepo = FakeServiceOrderRepository()
        ..onGetNotificationTemplate = (key) async {
          if (templateGate != null) await templateGate;
          return Ok(
            NotificationTemplate(
              key: key,
              body:
                  'Olá {cliente}, seu {aparelho} (OS #{os}) está pronto! Valor: {valor}.',
              enabled: templateEnabled,
            ),
          );
        };
      orderRepo.onSearchAccessories = (_, _) async =>
          const Ok(AccessoriesResult(results: [], suggestions: []));
      orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      orderRepo.onGetById = (_) async =>
          Ok(buildServiceOrder(id: 1001, status: StatusEnum.inProgress));
      orderRepo.onChangeStatus = (_, status) async =>
          Ok(buildServiceOrder(id: 1001, status: status));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<WhatsAppSessionRepository>.value(
              value: FakeWhatsAppSessionRepository(),
            ),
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
      return orderRepo;
    }

    Future<void> selectReady(WidgetTester tester) async {
      await tester.tap(find.bySemanticsIdentifier('orderDetails.status'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.status.ready').last,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('template habilitado: modal com prévia real e envio dos campos', (
      tester,
    ) async {
      final orderRepo = await pumpDetails(tester, templateEnabled: true);
      StatusEnum? changedTo;
      orderRepo.onChangeStatus = (_, status) async {
        changedTo = status;
        return Ok(buildServiceOrder(id: 1001, status: status));
      };

      await selectReady(tester);

      expect(
        find.text(
          'Olá Maria Silva, seu Televisor Samsung UN50 (OS #1001) está pronto! Valor: R\$ 150,00.',
        ),
        findsOneWidget,
      );
      expect(changedTo, isNull);

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.readyNotification.confirm'),
      );
      await tester.pumpAndSettle();

      expect(changedTo, StatusEnum.ready);
      expect(orderRepo.lastStatusNotification?.notifyCustomer, isTrue);
      expect(orderRepo.lastStatusNotification?.customMessage, isNull);
    });

    testWidgets(
      'clique rápido aguarda o template carregar antes de decidir o modal',
      (tester) async {
        final gate = Completer<void>();
        final orderRepo = await pumpDetails(
          tester,
          templateEnabled: true,
          templateGate: gate.future,
        );
        StatusEnum? changedTo;
        orderRepo.onChangeStatus = (_, status) async {
          changedTo = status;
          return Ok(buildServiceOrder(id: 1001, status: status));
        };

        await selectReady(tester);
        expect(changedTo, isNull);
        expect(
          find.bySemanticsIdentifier('orderDetails.readyNotification.confirm'),
          findsNothing,
        );

        gate.complete();
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('orderDetails.readyNotification.confirm'),
          findsOneWidget,
        );
        expect(changedTo, isNull);
      },
    );

    testWidgets('cancelar o modal não altera o status', (tester) async {
      final orderRepo = await pumpDetails(tester, templateEnabled: true);
      var calls = 0;
      orderRepo.onChangeStatus = (_, status) async {
        calls++;
        return Ok(buildServiceOrder(id: 1001, status: status));
      };

      await selectReady(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.readyNotification.cancel'),
      );
      await tester.pumpAndSettle();

      expect(calls, 0);
    });

    testWidgets(
      'template desabilitado: muda direto, sem modal nem notificação',
      (tester) async {
        final orderRepo = await pumpDetails(tester, templateEnabled: false);
        StatusEnum? changedTo;
        orderRepo.onChangeStatus = (_, status) async {
          changedTo = status;
          return Ok(buildServiceOrder(id: 1001, status: status));
        };

        await selectReady(tester);

        expect(
          find.bySemanticsIdentifier('orderDetails.readyNotification.confirm'),
          findsNothing,
        );
        expect(changedTo, StatusEnum.ready);
        expect(orderRepo.lastStatusNotification, isNull);
      },
    );

    testWidgets(
      'relê template e WhatsApp imediatamente antes de abrir o modal',
      (tester) async {
        // Na carga inicial o template estava desabilitado; o usuário então
        // abriu Configurações → Mensagens e habilitou o aviso.
        final orderRepo = await pumpDetails(tester, templateEnabled: false);
        var templateCalls = 0;
        orderRepo.onGetNotificationTemplate = (key) async {
          templateCalls++;
          return Ok(
            NotificationTemplate(
              key: key,
              body: 'Olá {cliente}, a OS #{os} está pronta!',
              enabled: true,
            ),
          );
        };

        await selectReady(tester);

        expect(templateCalls, 1);
        expect(
          find.bySemanticsIdentifier('orderDetails.readyNotification.confirm'),
          findsOneWidget,
        );

        await tester.tap(
          find.bySemanticsIdentifier('orderDetails.readyNotification.cancel'),
        );
        await tester.pumpAndSettle();
      },
    );
  });

  Future<void> pumpDetailsWithAlerts(
    WidgetTester tester, {
    required String deviceType,
    required OperationalAlerts alerts,
  }) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1080));
    final orderRepo = FakeServiceOrderRepository()
      ..onSearchAccessories = (_, _) async =>
          const Ok(AccessoriesResult(results: [], suggestions: []));
    orderRepo.onGetStatistics = () async =>
        Ok(makeDeviceStatistics(operationalAlerts: alerts));
    orderRepo.onGetById = (_) async => Ok(
      buildServiceOrder(
        id: 1001,
        customerDevice: ServiceOrderCustomerDevice(
          id: 501,
          code: 'AP-501',
          type: deviceType,
          brand: 'Samsung',
          model: 'UN50',
          colors: const ['Preto'],
        ),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ServiceOrderRepository>.value(value: orderRepo),
          Provider<WhatsAppSessionRepository>.value(
            value: FakeWhatsAppSessionRepository(),
          ),
          Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
          Provider<CustomerDeviceRepository>.value(
            value: FakeCustomerDeviceRepository(),
          ),
          ChangeNotifierProvider(create: (_) => WsDrawerController()),
        ],
        child: const MaterialApp(home: ServiceOrderDetailsPage(orderId: 1001)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mostra o ciclo médio de reparo do tipo do aparelho', (
    tester,
  ) async {
    await pumpDetailsWithAlerts(
      tester,
      deviceType: 'Televisor',
      alerts: const OperationalAlerts(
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
    );

    expect(
      find.bySemanticsIdentifier('orderDetails.repairCycle.deviceType'),
      findsOneWidget,
    );
    expect(find.text('Ciclo médio para Televisor: 4 dias'), findsOneWidget);
    expect(find.textContaining('12 OS'), findsNothing);
  });

  testWidgets('indica quando o tipo do aparelho não tem amostra de ciclo', (
    tester,
  ) async {
    await pumpDetailsWithAlerts(
      tester,
      deviceType: 'Geladeira',
      alerts: const OperationalAlerts(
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
    );

    expect(
      find.text('Sem amostra de ciclo médio para Geladeira'),
      findsOneWidget,
    );
  });

  testWidgets(
    'modal PRONTO bloqueia o envio automático quando o WhatsApp está desconectado',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1080));

      final orderRepo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      orderRepo.onGetNotificationTemplate = (key) async => Ok(
        NotificationTemplate(key: key, body: 'OS {os} pronta', enabled: true),
      );
      orderRepo.onGetById = (_) async =>
          Ok(buildServiceOrder(id: 1001, status: StatusEnum.inProgress));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<WhatsAppSessionRepository>.value(
              value: FakeWhatsAppSessionRepository(
                statusResult: Ok(buildWhatsAppSession(connected: false)),
              ),
            ),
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

      await tester.tap(find.bySemanticsIdentifier('orderDetails.status'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsIdentifier('orderDetails.status.ready'));
      await tester.pumpAndSettle();

      expect(find.text('Marcar OS como Pronto'), findsOneWidget);
      final checkbox = tester.widget<CheckboxListTile>(
        find.descendant(
          of: find.bySemanticsIdentifier(
            'orderDetails.readyNotification.notifyCustomer',
          ),
          matching: find.byType(CheckboxListTile),
        ),
      );
      expect(checkbox.value, isFalse);
      expect(checkbox.onChanged, isNull);
      expect(
        find.bySemanticsIdentifier(
          'orderDetails.readyNotification.notifyBlocked',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'A sessão do WhatsApp caiu. Reconecte em Configurações → Mensagens.',
        ),
        findsOneWidget,
      );
    },
  );
}
