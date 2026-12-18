import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_accordion.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_picker.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/models/customer_device/input_customer_contact.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/models/technician/technician.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/mobile_order_details_body.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_payments_card.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_tabs_section.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_flag_badge.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../support/fakes/fake_photo_capture.dart';
import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_service_order_photo_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../../support/fixtures/service_order_photo_list_fixture.dart';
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
            Provider<ServiceOrderPhotoRepository>.value(
              value: FakeServiceOrderPhotoRepository(),
            ),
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
      final addPaymentButton = tester.widget<FilledButton>(
        find.descendant(
          of: find.bySemanticsIdentifier('orderDetails.addPayment'),
          matching: find.byWidgetPredicate((widget) => widget is FilledButton),
        ),
      );
      expect(addPaymentButton.onPressed, isNull);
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
            Provider<ServiceOrderPhotoRepository>.value(
              value: FakeServiceOrderPhotoRepository(),
            ),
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
            Provider<ServiceOrderPhotoRepository>.value(
              value: FakeServiceOrderPhotoRepository(),
            ),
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
            Provider<ServiceOrderPhotoRepository>.value(
              value: FakeServiceOrderPhotoRepository(),
            ),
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
            Provider<ServiceOrderPhotoRepository>.value(
              value: FakeServiceOrderPhotoRepository(),
            ),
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
          Provider<ServiceOrderPhotoRepository>.value(
            value: FakeServiceOrderPhotoRepository(),
          ),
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
            Provider<ServiceOrderPhotoRepository>.value(
              value: FakeServiceOrderPhotoRepository(),
            ),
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

  group('seção Fotos (WORKS-114)', () {
    Future<void> pumpAt(
      WidgetTester tester,
      Size size, {
      OrderDetailsSection? initialSection,
      FakeServiceOrderPhotoRepository? photoRepo,
    }) async {
      configureDesktopTestViewport(tester, size: size);
      final repo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      repo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      repo.onGetById = (_) async => Ok(buildServiceOrder(id: 1001));
      await tester.pumpWidget(
        _orderPageApp(
          repo,
          initialSection: initialSection,
          photoRepo: photoRepo,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('desktop (800 ou mais) mostra a seção aberta', (tester) async {
      await pumpAt(
        tester,
        const Size(1280, 900),
        photoRepo: FakeServiceOrderPhotoRepository(
          list: buildPhotoList(items: samplePhotos()),
        ),
      );
      expect(find.text('Fotos'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('orderDetails.photos.qr'),
        findsOneWidget,
      );
    });

    testWidgets('desktop ignora ?section=photos: card aberto, sem acordeão', (
      tester,
    ) async {
      await pumpAt(
        tester,
        const Size(1280, 900),
        initialSection: OrderDetailsSection.photos,
        photoRepo: FakeServiceOrderPhotoRepository(
          list: buildPhotoList(items: samplePhotos()),
        ),
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.photos.toggle'),
        findsNothing,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.photos.qr'),
        findsOneWidget,
      );
    });

    testWidgets('abaixo de 800 vira acordeão recolhido, sem QR', (
      tester,
    ) async {
      await pumpAt(tester, const Size(799, 900));
      expect(find.text('Fotos'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('orderDetails.photos.toggle'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.photos.counter'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.photos.empty'),
        findsNothing,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.photos.qr'),
        findsNothing,
      );
    });

    testWidgets('celular com ?section=photos abre a seção e rola até ela', (
      tester,
    ) async {
      await pumpAt(
        tester,
        const Size(390, 844),
        initialSection: OrderDetailsSection.photos,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.photos.empty'),
        findsOneWidget,
      );
      final header = tester.getRect(
        find.bySemanticsIdentifier('orderDetails.photos.toggle'),
      );
      expect(header.top, greaterThanOrEqualTo(0));
      expect(header.bottom, lessThanOrEqualTo(844));
      final scrollable = tester.state<ScrollableState>(
        find
            .ancestor(
              of: find.bySemanticsIdentifier('orderDetails.photos.toggle'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scrollable.position.pixels, greaterThan(0));
      expect(
        find.textContaining('Escaneie o QR com o app no celular'),
        findsNothing,
      );
    });
  });

  group('captura de fotos no celular (WORKS-116)', () {
    late FakeServiceOrderPhotoRepository photoRepo;
    late FakePhotoPicker picker;

    Future<void> pumpMobile(
      WidgetTester tester, {
      bool withTechnician = true,
    }) async {
      configureDesktopTestViewport(tester, size: const Size(390, 844));
      final repo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      repo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      repo.onGetById = (_) async => Ok(
        buildServiceOrder(
          id: 1001,
          technician: withTechnician
              ? const ServiceOrderTechnician(id: 1, name: 'Carlos')
              : null,
        ),
      );
      photoRepo = FakeServiceOrderPhotoRepository();
      photoRepo.onCreateIntent = (_, _) async => Ok(
        PhotoUploadIntent(
          photoId: 41,
          uploadUrl: 'up/41',
          thumbnailUploadUrl: 'thumb/41',
          requiredHeaders: const {},
          expiresAt: DateTime.utc(2100),
        ),
      );
      photoRepo.onConfirm = (id) async {
        final photo = buildPhoto(id: id, category: PhotoCategory.pronto);
        // A releitura depois da confirmação já traz a foto.
        photoRepo.onList = (_, _) async =>
            Ok(Modified(buildPhotoList(items: [photo]), '"v2"'));
        return Ok(photo);
      };
      picker = FakePhotoPicker();
      await tester.pumpWidget(
        _orderPageApp(
          repo,
          initialSection: OrderDetailsSection.photos,
          photoRepo: photoRepo,
          photoCapture: PhotoCapture(
            picker: picker,
            compressor: PhotoCompressor(FakePhotoImageEncoder()),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('categoria e técnico da folha vão na intenção', (tester) async {
      await pumpMobile(tester);

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.photos.takePhoto'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nova foto'), findsOneWidget);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.photos.sheet.category.PRONTO'),
      );
      await tester.pump();
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.photos.sheet.camera'),
      );
      await tester.pumpAndSettle();

      expect(picker.sources, [PhotoSource.camera]);
      final request = photoRepo.intentCalls.single.request;
      expect(request.category, PhotoCategory.pronto);
      expect(request.technicianId, 1);
      expect(photoRepo.calls, contains('confirm:41'));
      expect(
        find.bySemanticsIdentifier('orderDetails.photos.photo.41'),
        findsOneWidget,
      );
    });

    testWidgets('toque duplo abre uma folha só', (tester) async {
      await pumpMobile(tester);
      // Dois disparos no mesmo quadro (botão e atalho), antes de a folha
      // bloquear o toque.
      final onTakePhoto = tester
          .widget<OrderPhotosAccordion>(find.byType(OrderPhotosAccordion))
          .onTakePhoto!;
      onTakePhoto();
      onTakePhoto();
      await tester.pumpAndSettle();

      expect(find.text('Nova foto'), findsOneWidget);
    });

    testWidgets('OS sem técnico: a folha exige o técnico', (tester) async {
      await pumpMobile(tester, withTechnician: false);

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.photos.cameraShortcut'),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.photos.sheet.gallery'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Informe o técnico'), findsOneWidget);
      expect(picker.sources, isEmpty);
      expect(photoRepo.intentCalls, isEmpty);
    });
  });

  group('cabeçalho das fotos no celular (WORKS-117)', () {
    Future<void> pumpMobilePhotos(
      WidgetTester tester, {
      required double width,
      required double textScale,
    }) async {
      configureDesktopTestViewport(tester, size: Size(width, 844));
      final repo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      repo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      repo.onGetById = (_) async => Ok(
        buildServiceOrder(
          id: 1001,
          technician: const ServiceOrderTechnician(id: 1, name: 'Carlos'),
        ),
      );
      await tester.pumpWidget(
        _orderPageApp(
          repo,
          initialSection: OrderDetailsSection.photos,
          photoRepo: FakeServiceOrderPhotoRepository(
            list: buildPhotoList(items: samplePhotos()),
          ),
          photoCapture: PhotoCapture(
            picker: FakePhotoPicker(),
            compressor: PhotoCompressor(FakePhotoImageEncoder()),
          ),
          textScaler: TextScaler.linear(textScale),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final width in const [360.0, 390.0]) {
      for (final textScale in const [1.0, 1.12, 1.25]) {
        testWidgets(
          'detalhe da OS em ${width.round()} px na escala $textScale, com '
          'câmera e seleção, sem overflow',
          (tester) async {
            await pumpMobilePhotos(tester, width: width, textScale: textScale);

            expect(
              find.bySemanticsIdentifier('orderDetails.photos.cameraShortcut'),
              findsOneWidget,
            );
            expect(
              find.bySemanticsIdentifier('orderDetails.photos.select'),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
            final header = tester.getRect(
              find.bySemanticsIdentifier('orderDetails.photos.toggle'),
            );
            expect(header.right, lessThanOrEqualTo(width));
          },
        );
      }
    }
  });

  group('Entrada e saída da OS preservam a hora original (WORKS-88)', () {
    final entry = DateTime(2026, 3, 10, 9, 56, 12, 345, 678);

    testWidgets('editar só o orçamento não envia entryDate', (tester) async {
      final order = buildServiceOrder(id: 1001, entryDate: entry);
      final repo = await _pumpOrderPage(tester, order);
      final bodies = _capturePatches(repo, order);

      await _startEditing(tester);
      await tester.enterText(
        _fieldIn('orderDetails.budget'),
        'Troca de bateria',
      );
      await _save(tester);

      expect(bodies, hasLength(1));
      expect(bodies.single.containsKey('entryDate'), isFalse);
      expect(bodies.single['budget'], 'Troca de bateria');
    });

    testWidgets(
      'escolher outro dia de entrada envia o dia com a hora original',
      (tester) async {
        final order = buildServiceOrder(id: 1001, entryDate: entry);
        final repo = await _pumpOrderPage(tester, order);
        final bodies = _capturePatches(repo, order);

        await _startEditing(tester);
        await _pickDay(
          tester,
          find.bySemanticsIdentifier('orderDetails.entryDate'),
          12,
        );
        await _save(tester);

        expect(bodies.single['entryDate'], '2026-03-12T09:56:12.345678');
      },
    );

    testWidgets(
      'o dia escolhido sobrevive a um rebuild da página antes de salvar',
      (tester) async {
        final order = buildServiceOrder(id: 1001, entryDate: entry);
        final repo = await _pumpOrderPage(tester, order);
        final bodies = _capturePatches(repo, order);

        await _startEditing(tester);
        await _pickDay(
          tester,
          find.bySemanticsIdentifier('orderDetails.entryDate'),
          12,
        );
        await tester.pumpWidget(_orderPageApp(repo));
        await tester.pumpAndSettle();
        await _save(tester);

        expect(bodies.single['entryDate'], '2026-03-12T09:56:12.345678');
      },
    );

    testWidgets('voltar ao dia original antes de salvar não envia entryDate', (
      tester,
    ) async {
      final order = buildServiceOrder(id: 1001, entryDate: entry);
      final repo = await _pumpOrderPage(tester, order);
      final bodies = _capturePatches(repo, order);

      await _startEditing(tester);
      final entryField = find.bySemanticsIdentifier('orderDetails.entryDate');
      await _pickDay(tester, entryField, 12);
      await _pickDay(tester, entryField, 10);
      await _save(tester);

      expect(bodies.single.containsKey('entryDate'), isFalse);
    });

    final departure = DateTime(2026, 3, 20, 17, 30);

    ServiceOrder closedOrder({
      required DateTime departureAt,
      List<ServiceOrderSummary> others = const [],
    }) => buildServiceOrder(
      id: 1001,
      status: StatusEnum.delivered,
      entryDate: entry,
      departureDate: departureAt,
      otherOrdersOfSameDevice: others,
    );

    testWidgets('confirmar o mesmo dia de saída não chama a API', (
      tester,
    ) async {
      final order = closedOrder(departureAt: departure);
      final repo = await _pumpOrderPage(tester, order);
      final calls = _captureDepartureCalls(repo, order);

      await _pickDay(tester, _departureField(), 20, confirmText: 'Salvar data');

      expect(calls, isEmpty);
    });

    testWidgets('outro dia de saída envia o novo dia às 17:30', (tester) async {
      final order = closedOrder(departureAt: departure);
      final repo = await _pumpOrderPage(tester, order);
      final calls = _captureDepartureCalls(repo, order);

      await _pickDay(tester, _departureField(), 18, confirmText: 'Salvar data');

      expect(calls.single.toIso8601String(), '2026-03-18T17:30:00.000');
    });

    testWidgets(
      'saída no dia da entrada com hora anterior à entrada usa a entrada',
      (tester) async {
        final order = closedOrder(departureAt: DateTime(2026, 3, 20, 8, 0));
        final repo = await _pumpOrderPage(tester, order);
        final calls = _captureDepartureCalls(repo, order);

        await _pickDay(
          tester,
          _departureField(),
          10,
          confirmText: 'Salvar data',
        );

        expect(calls.single.toIso8601String(), '2026-03-10T09:56:12.345678');
      },
    );

    testWidgets(
      'saída no dia da próxima OS com hora posterior usa a entrada da próxima OS',
      (tester) async {
        final order = closedOrder(
          departureAt: DateTime(2026, 3, 12, 17, 30),
          others: [
            buildServiceOrderSummary(
              id: 1002,
              entryDate: DateTime(2026, 3, 25, 9),
            ),
          ],
        );
        final repo = await _pumpOrderPage(tester, order);
        final calls = _captureDepartureCalls(repo, order);

        await _pickDay(
          tester,
          _departureField(),
          25,
          confirmText: 'Salvar data',
        );

        expect(calls.single.toIso8601String(), '2026-03-25T09:00:00.000');
      },
    );
  });

  group('Valores da OS não alterados não são regravados (WORKS-98)', () {
    testWidgets(
      'valor zerado (nulo na API) e só o orçamento editado não envia serviceValue',
      (tester) async {
        final order = buildServiceOrder(
          id: 1001,
          entryDate: _entryDay,
          serviceValue: Money.zero,
        );
        final repo = await _pumpOrderPage(tester, order);
        final bodies = _capturePatches(repo, order);

        await _startEditing(tester);
        await tester.enterText(
          _fieldIn('orderDetails.budget'),
          'Troca de bateria',
        );
        await _save(tester);

        expect(bodies.single.containsKey('serviceValue'), isFalse);
      },
    );

    testWidgets(
      'taxa zerada (nula na API) e só o orçamento editado não envia budgetFee',
      (tester) async {
        final order = buildServiceOrder(
          id: 1001,
          entryDate: _entryDay,
          budgetFee: Money.zero,
        );
        final repo = await _pumpOrderPage(tester, order);
        final bodies = _capturePatches(repo, order);

        await _startEditing(tester);
        await tester.enterText(
          _fieldIn('orderDetails.budget'),
          'Troca de bateria',
        );
        await _save(tester);

        expect(bodies.single.containsKey('budgetFee'), isFalse);
      },
    );

    testWidgets('valor zerado e informar 150,00 envia 150', (tester) async {
      final order = buildServiceOrder(
        id: 1001,
        entryDate: _entryDay,
        serviceValue: Money.zero,
      );
      final repo = await _pumpOrderPage(tester, order);
      final bodies = _capturePatches(repo, order);

      await _startEditing(tester);
      await tester.enterText(_fieldIn('orderDetails.serviceValue'), '150,00');
      await _save(tester);

      expect(bodies.single['serviceValue'], 150);
    });

    testWidgets('valor 100,00 trocado para 0,00 envia 0', (tester) async {
      final order = buildServiceOrder(
        id: 1001,
        entryDate: _entryDay,
        serviceValue: const Money.fromCents(10000),
      );
      final repo = await _pumpOrderPage(tester, order);
      final bodies = _capturePatches(repo, order);

      await _startEditing(tester);
      await tester.enterText(_fieldIn('orderDetails.serviceValue'), '0,00');
      await _save(tester);

      expect(bodies.single['serviceValue'], 0);
    });

    testWidgets('valor 100,00 sem alteração não envia serviceValue', (
      tester,
    ) async {
      final order = buildServiceOrder(
        id: 1001,
        entryDate: _entryDay,
        serviceValue: const Money.fromCents(10000),
      );
      final repo = await _pumpOrderPage(tester, order);
      final bodies = _capturePatches(repo, order);

      await _startEditing(tester);
      await tester.enterText(
        _fieldIn('orderDetails.budget'),
        'Troca de bateria',
      );
      await _save(tester);

      expect(bodies.single.containsKey('serviceValue'), isFalse);
    });
  });
  group('Detalhes da OS — redesign (WORKS-127)', () {
    Future<FakeServiceOrderRepository> pumpRich(
      WidgetTester tester, {
      Size size = const Size(1280, 900),
      TextScaler? textScaler,
      bool closed = false,
      bool revision = false,
      bool urgency = false,
      int? originOrderId,
    }) async {
      configureDesktopTestViewport(tester, size: size);
      final repo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      repo.onGetStatistics = () async => Ok(
        makeDeviceStatistics(
          operationalAlerts: const OperationalAlerts(
            averageRepairDaysByDeviceType: [
              AverageRepairDaysByDeviceType(
                deviceTypeId: 1,
                deviceTypeName: 'Notebook',
                averageDays: 8,
                sampleCount: 10,
              ),
            ],
          ),
        ),
      );
      repo.onGetById = (_) async => Ok(
        buildServiceOrder(
          id: 6,
          status: closed ? StatusEnum.delivered : StatusEnum.ready,
          revision: revision,
          urgency: urgency,
          originOrderId: originOrderId,
          customerDevice: const ServiceOrderCustomerDevice(
            id: 6,
            code: 'AP-006',
            type: 'Notebook',
            brand: 'Lenovo',
            model: 'ThinkPad T14',
            colors: ['Preto'],
          ),
          problem: 'Teclado com teclas falhando',
          budget: 'Troca do teclado ABNT2',
          observation: 'Retorno de revisão',
          serviceValue: revision ? Money.zero : const Money.fromCents(28000),
          budgetFee: revision ? Money.zero : const Money.fromCents(5000),
          accessories: const [
            ServiceOrderAccessory(id: 1, name: 'Carregador'),
            ServiceOrderAccessory(id: 2, name: 'Bolsa'),
            ServiceOrderAccessory(id: 3, name: 'Mouse'),
            ServiceOrderAccessory(id: 4, name: 'Fonte externa'),
          ],
          customer: const ServiceOrderCustomer(
            id: 10,
            name: 'Ana Beatriz Silva',
            notes: 'Prefere contato via WhatsApp',
            phones: [
              ServiceOrderCustomerPhone(
                id: 1,
                number: '11999991111',
                main: true,
              ),
              ServiceOrderCustomerPhone(
                id: 2,
                number: '11987654321',
                main: false,
                name: 'Trabalho',
              ),
            ],
          ),
          customerContacts: [
            ServiceOrderContact(
              id: 3,
              type: 'mensagem',
              automated: true,
              deliveryStatus: 'FAILED',
              deviceStatus: 'PRONTO',
              hasMadeContact: false,
              lastContact: DateTime(2026, 12, 9, 11),
              conversation: 'Notificação automática de Aparelho pronto',
              phone: '11999991111',
              phoneLabel: 'Telefone principal',
            ),
          ],
          otherOrdersOfSameDevice: [
            buildServiceOrderSummary(
              id: 842,
              status: StatusEnum.delivered,
              problem: 'Atualização de firmware e limpeza interna',
              entryDate: DateTime(2026, 3, 10, 9),
              departureDate: DateTime(2026, 3, 14, 17),
            ),
          ],
          otherCustomerDevices: const [
            ServiceOrderOtherDevice(
              id: 2,
              code: 'AP-002',
              type: 'Celular',
              brand: 'Apple',
              model: 'iPhone 14',
              serialNumber: 'F2LX98K10P',
              label: 'Aparelho da recepção, capa azul com adesivo da loja',
              lastOrderId: 2,
              lastOrderStatus: StatusEnum.inProgress,
            ),
            ServiceOrderOtherDevice(
              id: 3,
              code: 'AP-003',
              type: 'Tablet',
              brand: 'Apple',
              model: 'iPad',
            ),
          ],
        ),
      );
      await tester.pumpWidget(_orderPageApp(repo, textScaler: textScaler));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('abre na aba Contatos por padrão e troca para Histórico', (
      tester,
    ) async {
      await pumpRich(tester);

      expect(
        find.bySemanticsIdentifier('orderDetails.contact.conversation.3'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.historyItem.842'),
        findsNothing,
      );

      final historyTab = find.bySemanticsIdentifier(
        'orderDetails.tab.deviceHistory',
      );
      await tester.ensureVisible(historyTab);
      await tester.tap(historyTab);
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('orderDetails.historyItem.842'),
        findsOneWidget,
      );

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.historyItem.842'),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsIdentifier('orderDetails.historyItem.842.open'),
        findsOneWidget,
      );
      expect(find.textContaining('Diagnóstico:'), findsNothing);
      final problem = tester.widget<Text>(
        find.text('Atualização de firmware e limpeza interna'),
      );
      expect(problem.maxLines, 4);

      final devicesTab = find.bySemanticsIdentifier(
        'orderDetails.tab.otherDevices',
      );
      await tester.ensureVisible(devicesTab);
      await tester.tap(devicesTab);
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsIdentifier(
          'orderDetails.otherDevice.AP-002.latestOrder',
        ),
        findsOneWidget,
      );
      expect(find.text('OS-0002'), findsOneWidget);
    });

    testWidgets('mostra o chip "Origem: OS-XXXX" quando há OS de origem', (
      tester,
    ) async {
      await pumpRich(tester, originOrderId: 842);

      expect(find.text('Origem: OS-0842'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('orderDetails.originOrderLink'),
        findsOneWidget,
      );
    });

    testWidgets('botão de revisão segue a situação da OS', (tester) async {
      await pumpRich(tester);
      expect(find.text('Marcar como revisão'), findsOneWidget);
      expect(find.text('Reclassificar revisão'), findsNothing);
    });

    testWidgets('OS de revisão oferece reclassificar', (tester) async {
      await pumpRich(tester, revision: true);
      expect(find.text('Reclassificar revisão'), findsOneWidget);
      expect(find.text('Marcar como revisão'), findsNothing);
    });

    testWidgets('OS encerrada que não é revisão não mostra o botão', (
      tester,
    ) async {
      await pumpRich(tester, closed: true);
      expect(find.bySemanticsIdentifier('orderDetails.revision'), findsNothing);
    });

    testWidgets('telefone principal pode ser selecionado e copiado', (
      tester,
    ) async {
      await pumpRich(tester);
      expect(
        find.widgetWithText(SelectableText, '(11) 99999-1111'),
        findsOneWidget,
      );
    });

    testWidgets('mantém a aba ao trocar entre 2 e 1 coluna', (tester) async {
      await pumpRich(tester);
      final historyTab = find.bySemanticsIdentifier(
        'orderDetails.tab.deviceHistory',
      );
      await tester.ensureVisible(historyTab);
      await tester.tap(historyTab);
      await tester.pumpAndSettle();

      tester.view.physicalSize = const Size(1000, 900);
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('orderDetails.historyItem.842'),
        findsOneWidget,
      );
    });

    testWidgets('em 1 coluna, Pagamentos e Fotos vêm antes das abas', (
      tester,
    ) async {
      await pumpRich(tester, size: const Size(390, 844));
      final payments = tester.getTopLeft(find.byType(OrderPaymentsCard)).dy;
      final tabs = tester.getTopLeft(find.byType(OrderTabsSection)).dy;
      expect(payments, lessThan(tabs));
    });

    testWidgets('Outros Aparelhos sem overflow em 390px com rótulo longo', (
      tester,
    ) async {
      await pumpRich(
        tester,
        size: const Size(390, 844),
        textScaler: const TextScaler.linear(1.25),
      );
      final tab = find.bySemanticsIdentifier('orderDetails.tab.otherDevices');
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('OS registradas'), findsNothing);
      expect(find.text('Nenhuma OS registrada'), findsOneWidget);
    });

    testWidgets('OS encerrada trava status e desabilita selos', (tester) async {
      await pumpRich(tester, closed: true, urgency: true, revision: true);

      expect(
        find.bySemanticsIdentifier('orderDetails.statusLocked'),
        findsOneWidget,
      );
      expect(find.bySemanticsIdentifier('orderDetails.status'), findsNothing);
      expect(find.bySemanticsIdentifier('orderDetails.edit'), findsNothing);
      expect(
        find.bySemanticsIdentifier('orderDetails.editAccessories'),
        findsNothing,
      );

      for (final id in const [
        'orderDetails.urgency',
        'orderDetails.revision',
      ]) {
        final ink = tester.widget<InkWell>(
          find.descendant(
            of: find.bySemanticsIdentifier(id),
            matching: find.byType(InkWell),
          ),
        );
        expect(ink.onTap, isNull, reason: '$id deve estar desabilitado');
      }
    });

    for (final size in const [Size(1280, 900), Size(390, 844)]) {
      for (final scale in const [1.0, 1.25]) {
        testWidgets(
          'detalhes sem overflow em ${size.width.round()}px na escala $scale',
          (tester) async {
            await pumpRich(
              tester,
              size: size,
              revision: true,
              textScaler: TextScaler.linear(scale),
            );
            if (size.width < 800) {
              final more = find.text('Mais detalhes da OS');
              await tester.ensureVisible(more);
              await tester.tap(more);
              await tester.pumpAndSettle();
            }

            expect(
              find.bySemanticsIdentifier('orderDetails.repairCycle.deviceType'),
              findsOneWidget,
            );
            expect(
              find.text('Ciclo médio para Notebook: 8 dias'),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });

  group('Detalhes da OS — mobile (WORKS-136)', () {
    Future<FakeServiceOrderRepository> pumpMobileDetails(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      TextScaler? textScaler,
      bool closed = false,
      bool revision = false,
      bool urgency = false,
      int? originOrderId,
      bool canUndoClose = false,
    }) async {
      configureDesktopTestViewport(tester, size: size);
      final now = DateTime.now();
      final repo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      repo.onGetStatistics = () async => Ok(
        makeDeviceStatistics(
          operationalAlerts: const OperationalAlerts(
            averageRepairDaysByDeviceType: [
              AverageRepairDaysByDeviceType(
                deviceTypeId: 1,
                deviceTypeName: 'Notebook',
                averageDays: 8,
                sampleCount: 10,
              ),
            ],
          ),
        ),
      );
      repo.onGetById = (_) async => Ok(
        buildServiceOrder(
          id: 6,
          status: closed ? StatusEnum.delivered : StatusEnum.ready,
          revision: revision,
          urgency: urgency,
          originOrderId: originOrderId,
          problem: 'Teclado com teclas falhando',
          budget: 'Troca do teclado ABNT2',
          observation: 'Retorno de revisão',
          budgetFee: revision ? Money.zero : const Money.fromCents(5000),
          serviceValue: revision ? Money.zero : const Money.fromCents(28000),
          warrantyDays: 90,
          entryDate: DateTime(2026, 12, 1, 9),
          departureDate: closed ? DateTime(2026, 12, 10, 15) : null,
          closedAt: closed ? DateTime(2026, 12, 10, 15) : null,
          canUndoClose: closed && canUndoClose,
          undoCloseUntil: closed && canUndoClose
              ? now.add(const Duration(hours: 2))
              : null,
          technician: const ServiceOrderTechnician(id: 1, name: 'Carlos'),
          accessories: const [
            ServiceOrderAccessory(id: 1, name: 'Carregador'),
            ServiceOrderAccessory(id: 2, name: 'Bolsa'),
            ServiceOrderAccessory(id: 3, name: 'Mouse'),
            ServiceOrderAccessory(id: 4, name: 'Fonte externa'),
          ],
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
            notes: 'Prefere contato via WhatsApp',
            phones: [
              ServiceOrderCustomerPhone(
                id: 1,
                number: '11999991111',
                main: true,
              ),
              ServiceOrderCustomerPhone(
                id: 2,
                number: '11987654321',
                main: false,
                name: 'Trabalho',
              ),
            ],
          ),
          customerContacts: [
            ServiceOrderContact(
              id: 3,
              type: 'mensagem',
              automated: true,
              deliveryStatus: 'FAILED',
              deviceStatus: 'PRONTO',
              hasMadeContact: false,
              lastContact: DateTime(2026, 12, 9, 11),
              conversation: 'Notificação automática de Aparelho pronto',
              phone: '11999991111',
              phoneLabel: 'Telefone principal',
            ),
          ],
          otherOrdersOfSameDevice: [
            buildServiceOrderSummary(
              id: 842,
              status: StatusEnum.delivered,
              urgency: true,
              revision: true,
              problem: 'Atualização de firmware e limpeza interna',
              entryDate: DateTime(2026, 3, 10, 9),
              departureDate: DateTime(2026, 3, 14, 17),
            ),
          ],
          otherCustomerDevices: const [
            ServiceOrderOtherDevice(
              id: 2,
              code: 'AP-002',
              type: 'Celular',
              brand: 'Apple',
              model: 'iPhone 14',
              serialNumber: 'F2LX98K10P',
              lastOrderId: 2,
              lastOrderStatus: StatusEnum.inProgress,
            ),
          ],
        ),
      );
      await tester.pumpWidget(_orderPageApp(repo, textScaler: textScaler));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('OS encerrada, sem rodapé, termina acima da barra do Android', (
      tester,
    ) async {
      simulateAndroidNavigationBar(tester);
      await pumpMobileDetails(tester, closed: true);

      final body = find.descendant(
        of: find.byType(MobileOrderDetailsBody),
        matching: find.byType(SingleChildScrollView),
      );
      expect(tester.getRect(body.first).bottom, 844 - 48);
    });

    testWidgets('rodapé da OS aberta encosta no fim e recua só o botão', (
      tester,
    ) async {
      simulateAndroidNavigationBar(tester);
      await pumpMobileDetails(tester);

      expect(tester.getRect(find.byType(MobileOrderDetailsBody)).bottom, 844);
      expect(
        tester.getRect(find.bySemanticsIdentifier('orderDetails.edit')).bottom,
        lessThanOrEqualTo(844 - 48),
      );
    });

    testWidgets(
      'progressive disclosure: resumo, Mais detalhes recolhido, acordeões, abas e rodapé sem FAB',
      (tester) async {
        await pumpMobileDetails(
          tester,
          revision: true,
          urgency: true,
          originOrderId: 842,
        );

        // Código e status só na AppBar, sem repetir no card.
        Finder inAppBar(Finder matching) =>
            find.descendant(of: find.byType(AppBar), matching: matching);
        expect(find.text('OS-0006'), findsOneWidget);
        expect(inAppBar(find.text('OS-0006')), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.status'),
          findsOneWidget,
        );
        expect(
          inAppBar(find.bySemanticsIdentifier('orderDetails.status')),
          findsOneWidget,
        );
        // Aparelho, com as marcações ativas.
        expect(find.text('Notebook Lenovo · ThinkPad T14'), findsOneWidget);
        expect(find.text('AP-006'), findsOneWidget);
        expect(find.text('Urgente'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.originOrderLink'),
          findsOneWidget,
        );
        expect(find.text('Revisão'), findsOneWidget);
        expect(find.text('Origem: OS-0842'), findsOneWidget);

        // Urgência, revisão e editar aparelho só no menu ⋮.
        const menuIds = [
          'orderDetails.urgency',
          'orderDetails.revision',
          'orderDetails.editPhysicalDevice',
        ];
        for (final id in menuIds) {
          expect(find.bySemanticsIdentifier(id), findsNothing, reason: id);
        }
        final menu = find.bySemanticsIdentifier('orderDetails.moreActions');
        await tester.tap(menu);
        await tester.pumpAndSettle();
        for (final id in menuIds) {
          expect(find.bySemanticsIdentifier(id), findsOneWidget, reason: id);
        }
        expect(find.text('Marcar como não urgente'), findsOneWidget);
        expect(find.text('Reclassificar revisão'), findsOneWidget);
        await tester.tap(menu);
        await tester.pumpAndSettle();

        // Cliente.
        expect(find.text('Cliente: Ana Beatriz Silva'), findsOneWidget);
        expect(find.text('Principal'), findsOneWidget);
        expect(find.text('(11) 99999-1111'), findsWidgets);
        expect(find.text('+1'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.whatsapp.1'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.customerNotes'),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'Observação do cliente: Prefere contato via WhatsApp',
          ),
          findsOneWidget,
        );
        expect(find.text('Diagnóstico'), findsOneWidget);
        expect(find.text('Dados da OS'), findsOneWidget);

        expect(find.text('Problema relatado'), findsOneWidget);
        expect(find.text('Diagnóstico / Orçamento técnico'), findsOneWidget);
        expect(find.text('Teclado com teclas falhando'), findsOneWidget);
        expect(find.text('Troca do teclado ABNT2'), findsOneWidget);

        // "Mais detalhes da OS" inicia recolhido.
        expect(find.text('Mais detalhes da OS'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.moreDetails.toggle'),
          findsOneWidget,
        );
        // Dados principais à vista mesmo recolhido.
        expect(find.text('Data de entrada'), findsOneWidget);
        expect(find.text('90 dias'), findsOneWidget);
        expect(find.text('Técnico'), findsOneWidget);
        expect(find.text('Sem cobrança'), findsOneWidget);
        expect(find.text('Observações'), findsNothing);
        expect(
          find.bySemanticsIdentifier('orderDetails.editAccessories'),
          findsNothing,
        );

        await tester.ensureVisible(find.text('Mais detalhes da OS'));
        await tester.tap(find.text('Mais detalhes da OS'));
        await tester.pumpAndSettle();

        expect(find.text('Garantia: 90 dias após entrega'), findsOneWidget);
        expect(find.text('Carregador'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.editAccessories'),
          findsOneWidget,
        );
        expect(
          find.text('Revisão é sem cobrança. Desmarque a revisão para cobrar.'),
          findsOneWidget,
        );
        expect(find.text('Observações'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.repairCycle.deviceType'),
          findsOneWidget,
        );

        // Pagamentos em acordeão (revisão desabilita "Adicionar").
        expect(
          find.bySemanticsIdentifier('orderDetails.payments.toggle'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.addPayment'),
          findsNothing,
        );
        await tester.ensureVisible(
          find.bySemanticsIdentifier('orderDetails.payments.toggle'),
        );
        await tester.tap(
          find.bySemanticsIdentifier('orderDetails.payments.toggle'),
        );
        await tester.pumpAndSettle();
        final addPayment = tester.widget<FilledButton>(
          find.descendant(
            of: find.bySemanticsIdentifier('orderDetails.addPayment'),
            matching: find.byWidgetPredicate(
              (widget) => widget is FilledButton,
            ),
          ),
        );
        expect(addPayment.onPressed, isNull);
        expect(find.text('Nenhum pagamento registrado'), findsOneWidget);

        // Fotos em acordeão (OrderPhotosAccordion).
        expect(find.byType(OrderPhotosAccordion), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.photos.toggle'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.photos.empty'),
          findsNothing,
        );
        await tester.ensureVisible(
          find.bySemanticsIdentifier('orderDetails.photos.toggle'),
        );
        await tester.tap(
          find.bySemanticsIdentifier('orderDetails.photos.toggle'),
        );
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('orderDetails.photos.empty'),
          findsOneWidget,
        );

        // Aba Contatos: falha do WhatsApp dentro do card do contato.
        expect(
          find.bySemanticsIdentifier('orderDetails.tab.contacts'),
          findsOneWidget,
        );
        final contactCard = find.bySemanticsIdentifier(
          'orderDetails.contact.card.3',
        );
        expect(contactCard, findsOneWidget);
        expect(
          find.descendant(
            of: contactCard,
            matching: find.bySemanticsIdentifier(
              'orderDetails.contact.failedBadge.3',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: contactCard,
            matching: find.bySemanticsIdentifier(
              'orderDetails.contact.sendWhatsApp.3',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: contactCard,
            matching: find.bySemanticsIdentifier(
              'orderDetails.contact.markSent.3',
            ),
          ),
          findsOneWidget,
        );

        // Aba Histórico: selos compactos e datas em mono no card expandido.
        final historyTab = find.bySemanticsIdentifier(
          'orderDetails.tab.deviceHistory',
        );
        await tester.ensureVisible(historyTab);
        await tester.tap(historyTab);
        await tester.pumpAndSettle();
        final historyCard = find.bySemanticsIdentifier(
          'orderDetails.historyItem.842',
        );
        expect(historyCard, findsOneWidget);
        final flags = tester.widgetList<WsFlagBadge>(
          find.descendant(of: historyCard, matching: find.byType(WsFlagBadge)),
        );
        expect(flags, hasLength(2));
        expect(flags.every((flag) => flag.compact), isTrue);
        final entryDateText = tester.widget<Text>(
          find.descendant(
            of: historyCard,
            matching: find.textContaining('Entrada: 10/03 09:00'),
          ),
        );
        expect(entryDateText.style?.fontFamily, WsFonts.mono);
        await tester.tap(historyCard);
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('orderDetails.historyItem.842.open'),
          findsOneWidget,
        );

        // Aba Outros Aparelhos.
        final devicesTab = find.bySemanticsIdentifier(
          'orderDetails.tab.otherDevices',
        );
        await tester.ensureVisible(devicesTab);
        await tester.tap(devicesTab);
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier(
            'orderDetails.otherDevice.AP-002.latestOrder',
          ),
          findsOneWidget,
        );

        // Rodapé fixo e ausência do FAB de voltar ao topo.
        expect(find.bySemanticsIdentifier('orderDetails.edit'), findsOneWidget);
        expect(find.text('Editar OS'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.scrollToTop'),
          findsNothing,
        );
      },
    );

    testWidgets('aviso de falha abre a aba Contatos e rola até ela', (
      tester,
    ) async {
      await pumpMobileDetails(tester);
      final tab = find.bySemanticsIdentifier('orderDetails.tab.otherDevices');
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      final card = find.bySemanticsIdentifier('orderDetails.contact.card.3');
      expect(card, findsNothing);

      final banner = find.bySemanticsIdentifier(
        'orderDetails.failedNotification',
      );
      await tester.ensureVisible(banner);
      await tester.tap(banner);
      await tester.pumpAndSettle();

      expect(card, findsOneWidget);
      expect(tester.getRect(card).top, lessThan(844));
    });

    testWidgets('menu ⋮ marca a OS como urgente', (tester) async {
      final repo = await pumpMobileDetails(tester);
      final calls = <bool>[];
      repo.onSetUrgency = (_, urgency) async {
        calls.add(urgency);
        return Ok(buildServiceOrder(id: 6, urgency: urgency));
      };
      await tester.tap(find.bySemanticsIdentifier('orderDetails.moreActions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marcar como urgente'));
      await tester.pumpAndSettle();
      expect(calls, [true]);
    });

    testWidgets('seletor de status mantém grupos e descrições do app', (
      tester,
    ) async {
      await pumpMobileDetails(tester, revision: true, originOrderId: 842);
      await tester.tap(find.bySemanticsIdentifier('orderDetails.status'));
      await tester.pumpAndSettle();

      expect(find.text('ANDAMENTO'), findsOneWidget);
      expect(find.text('ENCERRAR OS'), findsOneWidget);
      for (final description in const [
        'Recebido, aguardando análise',
        'Em análise ou conserto na bancada',
        'Orçamento enviado ao cliente',
        'Cliente aprovou o orçamento',
        'Cliente recusou o orçamento',
        'Conserto concluído, aguardando retirada',
        'Retirado pelo cliente; começa a garantia',
        'Aparelho descartado; encerra a OS',
      ]) {
        expect(find.text(description), findsOneWidget);
      }
      for (final status in const [
        'newDevice',
        'inProgress',
        'waitingApproval',
        'approved',
        'notApproved',
        'ready',
        'delivered',
        'disposed',
      ]) {
        expect(
          find.bySemanticsIdentifier('orderDetails.status.$status'),
          findsOneWidget,
          reason: status,
        );
      }
    });

    testWidgets(
      'rodapé Editar OS vira Cancelar + Salvar alterações e salva a edição',
      (tester) async {
        final repo = await pumpMobileDetails(tester);
        final updated = <Map<String, dynamic>>[];
        repo.onUpdate = (_, input) async {
          updated.add(input.toJson());
          return Ok(buildServiceOrder(id: 6, status: StatusEnum.ready));
        };

        expect(find.text('Editar OS'), findsOneWidget);
        await tester.tap(find.bySemanticsIdentifier('orderDetails.edit'));
        await tester.pumpAndSettle();

        expect(find.text('Cancelar'), findsOneWidget);
        expect(find.text('Salvar alterações'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.cancelEdit'),
          findsOneWidget,
        );
        expect(find.bySemanticsIdentifier('orderDetails.save'), findsOneWidget);
        expect(find.bySemanticsIdentifier('orderDetails.edit'), findsNothing);
        // Em edição, "Mais detalhes da OS" abre para expor todos os campos.
        expect(find.text('Valores'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.problem'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.budget'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.entryDate'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.serviceValue'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.technician'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.observation'),
          findsOneWidget,
        );

        final budgetField = _fieldIn('orderDetails.budget');
        await tester.ensureVisible(budgetField);
        await tester.enterText(budgetField, 'Troca de tela');
        await tester.tap(find.bySemanticsIdentifier('orderDetails.save'));
        await tester.pumpAndSettle();

        expect(updated, hasLength(1));
        expect(updated.single['budget'], 'Troca de tela');
        expect(find.text('Editar OS'), findsOneWidget);
        expect(find.bySemanticsIdentifier('orderDetails.save'), findsNothing);

        await tester.tap(find.bySemanticsIdentifier('orderDetails.edit'));
        await tester.pumpAndSettle();
        final budgetAgain = _fieldIn('orderDetails.budget');
        await tester.ensureVisible(budgetAgain);
        await tester.enterText(budgetAgain, 'Não deve salvar');
        await tester.tap(find.bySemanticsIdentifier('orderDetails.cancelEdit'));
        await tester.pumpAndSettle();

        expect(updated, hasLength(1));
        expect(find.text('Editar OS'), findsOneWidget);
      },
    );

    testWidgets(
      'OS encerrada mantém banner, status travado, campos bloqueados e desfazer encerramento',
      (tester) async {
        await pumpMobileDetails(
          tester,
          closed: true,
          canUndoClose: true,
          urgency: true,
          revision: true,
        );

        expect(find.text('OS-0006 encerrada como Entregue'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.statusLocked'),
          findsOneWidget,
        );
        expect(find.bySemanticsIdentifier('orderDetails.status'), findsNothing);
        expect(find.bySemanticsIdentifier('orderDetails.edit'), findsNothing);
        expect(find.text('Editar OS'), findsNothing);
        expect(
          find.bySemanticsIdentifier('orderDetails.undoClosure'),
          findsOneWidget,
        );
        expect(find.textContaining('Desfazer encerramento'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.scrollToTop'),
          findsNothing,
        );
        final menu = find.bySemanticsIdentifier('orderDetails.moreActions');
        await tester.ensureVisible(menu);
        await tester.tap(menu);
        await tester.pumpAndSettle();
        for (final (id, enabled) in const [
          ('orderDetails.urgency', false),
          ('orderDetails.revision', false),
          ('orderDetails.editPhysicalDevice', true),
        ]) {
          final item = tester.widget<MenuItemButton>(
            find.descendant(
              of: find.bySemanticsIdentifier(id),
              matching: find.byType(MenuItemButton),
            ),
          );
          expect(item.enabled, enabled, reason: id);
        }
        await tester.tap(menu);
        await tester.pumpAndSettle();
        // Encerrada: nada a corrigir, então sem o aviso de falha.
        expect(
          find.bySemanticsIdentifier('orderDetails.failedNotification'),
          findsNothing,
        );

        await tester.ensureVisible(find.text('Mais detalhes da OS'));
        await tester.tap(find.text('Mais detalhes da OS'));
        await tester.pumpAndSettle();
        expect(find.text('Observações'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(
          find.bySemanticsIdentifier('orderDetails.editAccessories'),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.departureDate'),
          findsOneWidget,
        );

        final undo = find.bySemanticsIdentifier('orderDetails.undoClosure');
        await tester.ensureVisible(undo);
        await tester.tap(undo);
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsIdentifier('orderDetails.undoClosure.confirm'),
          findsOneWidget,
        );
        await tester.tap(
          find.bySemanticsIdentifier('orderDetails.undoClosure.cancel'),
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets('mobile 390x844 na escala 1.3 sem overflow nos estados', (
      tester,
    ) async {
      await pumpMobileDetails(
        tester,
        revision: true,
        originOrderId: 842,
        textScaler: const TextScaler.linear(1.3),
      );
      expect(tester.takeException(), isNull);

      Future<void> tapVisible(Finder target, {String? reason}) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: reason);
      }

      await tapVisible(find.text('Mais detalhes da OS'));
      await tapVisible(
        find.bySemanticsIdentifier('orderDetails.payments.toggle'),
      );
      await tapVisible(
        find.bySemanticsIdentifier('orderDetails.photos.toggle'),
      );
      for (final tab in const [
        'orderDetails.tab.deviceHistory',
        'orderDetails.tab.otherDevices',
        'orderDetails.tab.contacts',
      ]) {
        await tapVisible(find.bySemanticsIdentifier(tab), reason: tab);
      }

      await tester.tap(find.bySemanticsIdentifier('orderDetails.edit'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Salvar alterações'), findsOneWidget);

      await tester.tap(find.bySemanticsIdentifier('orderDetails.cancelEdit'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Editar OS'), findsOneWidget);
    });

    testWidgets('OS encerrada em 390x844 na escala 1.3 sem overflow', (
      tester,
    ) async {
      await pumpMobileDetails(
        tester,
        closed: true,
        canUndoClose: true,
        urgency: true,
        revision: true,
        textScaler: const TextScaler.linear(1.3),
      );
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Mais detalhes da OS'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mais detalhes da OS'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final undo = find.bySemanticsIdentifier('orderDetails.undoClosure');
      await tester.ensureVisible(undo);
      await tester.pumpAndSettle();
      await tester.tap(undo);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.undoClosure.cancel'),
      );
      await tester.pumpAndSettle();
    });
  });

  group('Detalhes da OS — mobile edição focada (WORKS-147)', () {
    Future<FakeServiceOrderRepository> pumpFocusedEdit(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      TextScaler? textScaler,
      bool revision = false,
      bool feeCollected = false,
      double keyboardInset = 0,
    }) async {
      configureDesktopTestViewport(tester, size: size);
      if (keyboardInset > 0) {
        tester.view.viewInsets = FakeViewPadding(bottom: keyboardInset);
        addTearDown(tester.view.resetViewInsets);
      }
      final budgetFee = revision ? Money.zero : const Money.fromCents(5000);
      final repo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
      repo.onGetStatistics = () async => Ok(makeDeviceStatistics());
      repo.onGetById = (_) async => Ok(
        buildServiceOrder(
          id: 6,
          status: StatusEnum.ready,
          revision: revision,
          problem: 'Teclado com teclas falhando',
          budget: 'Troca do teclado ABNT2',
          observation: 'Retorno de revisão',
          budgetFee: budgetFee,
          serviceValue: revision ? Money.zero : const Money.fromCents(28000),
          warrantyDays: 90,
          entryDate: DateTime(2026, 12, 1, 9),
          technician: const ServiceOrderTechnician(id: 1, name: 'Carlos'),
          payments: feeCollected
              ? [
                  ServiceOrderPayment(
                    id: 1,
                    paymentDate: DateTime(2026, 12, 1, 10),
                    paymentType: 'PIX',
                    paymentValue: budgetFee,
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
            phones: [
              ServiceOrderCustomerPhone(
                id: 1,
                number: '11999991111',
                main: true,
              ),
            ],
          ),
        ),
      );
      await tester.pumpWidget(_orderPageApp(repo, textScaler: textScaler));
      await tester.pumpAndSettle();
      return repo;
    }

    Future<void> enterFocusedEdit(WidgetTester tester) async {
      await tester.tap(find.bySemanticsIdentifier('orderDetails.edit'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'entrar em edição mostra cabeçalho próprio, faixa, 4 cards e rodapé focados',
      (tester) async {
        await pumpFocusedEdit(tester);
        expect(find.bySemanticsIdentifier('orderDetails.edit'), findsOneWidget);
        expect(find.text('Editar OS'), findsOneWidget);
        expect(find.bySemanticsIdentifier('navigation.back'), findsNothing);

        await enterFocusedEdit(tester);

        // Barra superior própria substitui a AppBar padrão do WsScaffold.
        expect(find.byType(AppBar), findsNothing);
        expect(find.bySemanticsIdentifier('navigation.back'), findsNothing);
        expect(
          find.textContaining('Editar OS-0006', findRichText: true),
          findsOneWidget,
        );
        expect(
          find.text('Ana Beatriz Silva · Notebook Lenovo ThinkPad T14'),
          findsOneWidget,
        );
        final close = find.byTooltip('Cancelar edição');
        expect(close, findsOneWidget);
        expect(tester.getSize(close), const Size(44, 44));

        // Faixa de contexto compacta.
        expect(
          find.text('Altere os campos desejados e toque em Salvar alterações.'),
          findsOneWidget,
        );

        // Apenas os 4 cards operacionais.
        for (final title in const [
          'Diagnóstico',
          'Datas e garantia',
          'Valores',
          'Responsável e notas',
        ]) {
          expect(find.text(title), findsOneWidget, reason: title);
        }
        expect(
          find.text('Problema relatado *', findRichText: true),
          findsOneWidget,
        );
        expect(find.text('Data de entrada'), findsOneWidget);
        expect(find.text('Garantia (dias)'), findsOneWidget);
        expect(find.text('Taxa de orçamento'), findsOneWidget);
        expect(find.text('Valor do serviço'), findsOneWidget);
        expect(find.text('Técnico responsável'), findsOneWidget);
        expect(find.text('Observações'), findsOneWidget);

        // Modo leitura (resumo, mais detalhes, pagamentos, fotos e abas) some.
        expect(find.text('Mais detalhes da OS'), findsNothing);
        expect(find.bySemanticsIdentifier('orderDetails.status'), findsNothing);
        expect(
          find.bySemanticsIdentifier('orderDetails.payments.toggle'),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.photos.toggle'),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.tab.contacts'),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier('orderDetails.editAccessories'),
          findsNothing,
        );

        // Rodapé fixo focado.
        expect(find.text('Cancelar'), findsOneWidget);
        expect(find.text('Salvar alterações'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('orderDetails.cancelEdit'),
          findsOneWidget,
        );
        expect(find.bySemanticsIdentifier('orderDetails.save'), findsOneWidget);
        expect(find.bySemanticsIdentifier('orderDetails.edit'), findsNothing);
      },
    );

    testWidgets(
      'cancelar pelo × e pelo botão Cancelar volta à leitura sem salvar',
      (tester) async {
        final repo = await pumpFocusedEdit(tester);
        final updates = <Map<String, dynamic>>[];
        repo.onUpdate = (_, input) async {
          updates.add(input.toJson());
          return Ok(buildServiceOrder(id: 6, status: StatusEnum.ready));
        };

        await enterFocusedEdit(tester);
        await tester.enterText(
          _fieldIn('orderDetails.problem'),
          'Rascunho descartado pelo ×',
        );
        await tester.tap(find.byTooltip('Cancelar edição'));
        await tester.pumpAndSettle();

        expect(updates, isEmpty);
        expect(find.text('Editar OS'), findsOneWidget);
        expect(find.bySemanticsIdentifier('orderDetails.save'), findsNothing);
        expect(find.text('Teclado com teclas falhando'), findsOneWidget);

        await enterFocusedEdit(tester);
        final problemField = _fieldIn('orderDetails.problem');
        expect(
          tester.widget<TextField>(problemField).controller?.text,
          'Teclado com teclas falhando',
        );
        await tester.enterText(problemField, 'Rascunho descartado pelo rodapé');
        await tester.tap(find.bySemanticsIdentifier('orderDetails.cancelEdit'));
        await tester.pumpAndSettle();

        expect(updates, isEmpty);
        expect(find.text('Editar OS'), findsOneWidget);
        expect(find.text('Teclado com teclas falhando'), findsOneWidget);
      },
    );

    testWidgets(
      'valida problema obrigatório e salva os campos alterados sem regravar valores iguais',
      (tester) async {
        final repo = await pumpFocusedEdit(tester);
        final updates = <Map<String, dynamic>>[];
        repo.onUpdate = (_, input) async {
          updates.add(input.toJson());
          return Ok(buildServiceOrder(id: 6, status: StatusEnum.ready));
        };

        await enterFocusedEdit(tester);
        await tester.enterText(_fieldIn('orderDetails.problem'), '');
        await tester.tap(find.bySemanticsIdentifier('orderDetails.save'));
        await tester.pumpAndSettle();

        expect(updates, isEmpty);
        expect(find.text('O campo problema é obrigatório'), findsOneWidget);
        expect(find.bySemanticsIdentifier('orderDetails.save'), findsOneWidget);

        Future<void> fill(String identifier, String text) async {
          final field = _fieldIn(identifier);
          await tester.ensureVisible(field);
          await tester.pumpAndSettle();
          await tester.enterText(field, text);
          await tester.pump();
        }

        await fill('orderDetails.problem', 'Teclado substituído');
        await fill('orderDetails.budget', 'Troca completa do teclado');
        await fill('orderDetails.observation', 'Notas internas');
        await fill('orderDetails.warrantyDays', '120');
        await fill('orderDetails.serviceValue', '300,00');
        await tester.tap(find.bySemanticsIdentifier('orderDetails.save'));
        await tester.pumpAndSettle();

        expect(updates, hasLength(1));
        final body = updates.single;
        expect(body['problem'], 'Teclado substituído');
        expect(body['budget'], 'Troca completa do teclado');
        expect(body['observation'], 'Notas internas');
        expect(body['warrantyDays'], 120);
        expect(body['serviceValue'], 300);
        expect(body.containsKey('budgetFee'), isFalse);
        expect(body.containsKey('entryDate'), isFalse);
        expect(find.text('Editar OS'), findsOneWidget);
        expect(find.bySemanticsIdentifier('orderDetails.save'), findsNothing);
      },
    );

    testWidgets('data de entrada escolhida no mobile mantém a hora original', (
      tester,
    ) async {
      final repo = await pumpFocusedEdit(tester);
      final updates = <Map<String, dynamic>>[];
      repo.onUpdate = (_, input) async {
        updates.add(input.toJson());
        return Ok(buildServiceOrder(id: 6, status: StatusEnum.ready));
      };

      await enterFocusedEdit(tester);
      await _pickDay(
        tester,
        find.bySemanticsIdentifier('orderDetails.entryDate'),
        12,
      );
      await tester.tap(find.bySemanticsIdentifier('orderDetails.save'));
      await tester.pumpAndSettle();

      expect(updates, hasLength(1));
      expect(updates.single['entryDate'], '2026-12-12T09:00:00.000');
    });

    testWidgets(
      'OS de revisão trava taxa e valor e exibe o aviso de sem cobrança',
      (tester) async {
        await pumpFocusedEdit(tester, revision: true);
        await enterFocusedEdit(tester);

        expect(
          find.text('Revisão é sem cobrança. Desmarque a revisão para cobrar.'),
          findsOneWidget,
        );
        expect(find.byIcon(Symbols.lock), findsNWidgets(2));
        expect(find.text('Taxa coletada'), findsNothing);
        expect(find.text('Taxa pendente'), findsNothing);

        for (final id in const [
          'orderDetails.budgetFee',
          'orderDetails.serviceValue',
        ]) {
          final field = tester.widget<TextField>(_fieldIn(id));
          expect(field.enabled, isFalse, reason: id);
          expect(field.style?.color, WsColors.textSecondary, reason: id);
        }
      },
    );

    testWidgets(
      'OS comum com taxa coletada trava só a taxa e mostra a pílula Taxa coletada',
      (tester) async {
        final repo = await pumpFocusedEdit(tester, feeCollected: true);
        final updates = <Map<String, dynamic>>[];
        repo.onUpdate = (_, input) async {
          updates.add(input.toJson());
          return Ok(buildServiceOrder(id: 6, status: StatusEnum.ready));
        };
        await enterFocusedEdit(tester);

        expect(
          find.text('Revisão é sem cobrança. Desmarque a revisão para cobrar.'),
          findsNothing,
        );
        expect(find.text('Taxa coletada'), findsOneWidget);
        expect(find.text('Taxa pendente'), findsNothing);
        expect(find.byIcon(Symbols.lock), findsOneWidget);

        final budgetFeeField = tester.widget<TextField>(
          _fieldIn('orderDetails.budgetFee'),
        );
        expect(budgetFeeField.enabled, isFalse);
        expect(budgetFeeField.style?.color, WsColors.textSecondary);
        expect(
          tester
              .widget<TextField>(_fieldIn('orderDetails.serviceValue'))
              .enabled,
          isTrue,
        );

        final serviceField = _fieldIn('orderDetails.serviceValue');
        await tester.ensureVisible(serviceField);
        await tester.pumpAndSettle();
        await tester.enterText(serviceField, '320,00');
        await tester.tap(find.bySemanticsIdentifier('orderDetails.save'));
        await tester.pumpAndSettle();

        expect(updates, hasLength(1));
        expect(updates.single['serviceValue'], 320);
        expect(updates.single.containsKey('budgetFee'), isFalse);
      },
    );

    testWidgets(
      '390x844 com fonte 1.3x e teclado aberto não tem overflow na edição focada',
      (tester) async {
        await pumpFocusedEdit(
          tester,
          textScaler: const TextScaler.linear(1.3),
          keyboardInset: 300,
        );
        await enterFocusedEdit(tester);

        expect(tester.takeException(), isNull);
        expect(find.text('Cancelar'), findsOneWidget);
        expect(find.text('Salvar alterações'), findsOneWidget);
        expect(find.bySemanticsIdentifier('orderDetails.save'), findsOneWidget);

        final scrollable = find.byType(SingleChildScrollView).first;
        await tester.drag(scrollable, const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.drag(scrollable, const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Editar aparelho físico — tensão no PATCH (WORKS-164)', () {
    testWidgets('selecionar «Não informado» envia voltage "" no PATCH', (
      tester,
    ) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1080));
      final order = buildServiceOrder(
        id: 1001,
        customerDevice: const ServiceOrderCustomerDevice(
          id: 501,
          code: 'AP-501',
          type: 'Televisor',
          brand: 'Samsung',
          model: 'UN50',
          colors: ['Preto'],
          voltage: DeviceVoltage.v127,
        ),
      );
      final orderRepo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async {
          return const Ok(AccessoriesResult(results: [], suggestions: []));
        }
        ..onGetStatistics = (() async => Ok(makeDeviceStatistics()))
        ..onGetById = ((_) async => Ok(order));
      final updates = <Map<String, dynamic>>[];
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onUpdate = (id, input) async {
          updates.add(input.toJson());
          return Ok(buildCustomerDeviceDetail(id: id));
        };

      await tester.pumpWidget(_orderPageApp(orderRepo, deviceRepo: deviceRepo));
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.editPhysicalDevice'),
      );
      await tester.pumpAndSettle();
      final voltage = find.bySemanticsIdentifier(
        'orderDetails.physicalDevice.voltage',
      );
      await tester.ensureVisible(voltage);
      await tester.tap(voltage);
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier(
          'orderDetails.physicalDevice.voltage.notInformed',
        ),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.save'),
      );
      await tester.pumpAndSettle();

      expect(updates, hasLength(1));
      expect(updates.single['voltage'], '');
    });

    testWidgets('escolher um enum envia o literal no PATCH', (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1080));
      final order = buildServiceOrder(
        id: 1001,
        customerDevice: const ServiceOrderCustomerDevice(
          id: 501,
          code: 'AP-501',
          type: 'Televisor',
          brand: 'Samsung',
          model: 'UN50',
          colors: ['Preto'],
        ),
      );
      final orderRepo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async {
          return const Ok(AccessoriesResult(results: [], suggestions: []));
        }
        ..onGetStatistics = (() async => Ok(makeDeviceStatistics()))
        ..onGetById = ((_) async => Ok(order));
      final updates = <Map<String, dynamic>>[];
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onUpdate = (id, input) async {
          updates.add(input.toJson());
          return Ok(buildCustomerDeviceDetail(id: id));
        };

      await tester.pumpWidget(_orderPageApp(orderRepo, deviceRepo: deviceRepo));
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.editPhysicalDevice'),
      );
      await tester.pumpAndSettle();
      final voltage = find.bySemanticsIdentifier(
        'orderDetails.physicalDevice.voltage',
      );
      await tester.ensureVisible(voltage);
      await tester.tap(voltage);
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier(
          'orderDetails.physicalDevice.voltage.bivolt',
        ),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.save'),
      );
      await tester.pumpAndSettle();

      expect(updates, hasLength(1));
      expect(updates.single['voltage'], 'BIVOLT');
    });

    testWidgets('salvar sem alterar a tensão não envia voltage no PATCH', (
      tester,
    ) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1080));
      final order = buildServiceOrder(
        id: 1001,
        customerDevice: const ServiceOrderCustomerDevice(
          id: 501,
          code: 'AP-501',
          type: 'Televisor',
          brand: 'Samsung',
          model: 'UN50',
          colors: ['Preto'],
          voltage: DeviceVoltage.v127,
        ),
      );
      final orderRepo = FakeServiceOrderRepository()
        ..onSearchAccessories = (_, _) async {
          return const Ok(AccessoriesResult(results: [], suggestions: []));
        }
        ..onGetStatistics = (() async => Ok(makeDeviceStatistics()))
        ..onGetById = ((_) async => Ok(order));
      final updates = <Map<String, dynamic>>[];
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onUpdate = (id, input) async {
          updates.add(input.toJson());
          return Ok(buildCustomerDeviceDetail(id: id));
        };

      await tester.pumpWidget(_orderPageApp(orderRepo, deviceRepo: deviceRepo));
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.editPhysicalDevice'),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.physicalDevice.save'),
      );
      await tester.pumpAndSettle();

      expect(updates, hasLength(1));
      expect(updates.single.containsKey('voltage'), isFalse);
    });
  });
}

Widget _orderPageApp(
  FakeServiceOrderRepository orderRepo, {
  OrderDetailsSection? initialSection,
  FakeServiceOrderPhotoRepository? photoRepo,
  PhotoCapture? photoCapture,
  TextScaler? textScaler,
  FakeCustomerDeviceRepository? deviceRepo,
}) {
  return MultiProvider(
    providers: [
      Provider<ServiceOrderPhotoRepository>.value(
        value: photoRepo ?? FakeServiceOrderPhotoRepository(),
      ),
      Provider<ServiceOrderRepository>.value(value: orderRepo),
      Provider<WhatsAppSessionRepository>.value(
        value: FakeWhatsAppSessionRepository(),
      ),
      Provider<CatalogRepository>.value(
        value: FakeCatalogRepository(
          techniciansResult: Ok([
            Technician(id: 1, name: 'Carlos', number: '11999999999'),
          ]),
        ),
      ),
      Provider<CustomerDeviceRepository>.value(
        value: deviceRepo ?? FakeCustomerDeviceRepository(),
      ),
      ChangeNotifierProvider(create: (_) => WsDrawerController()),
    ],
    child: MaterialApp(
      builder: textScaler == null
          ? null
          : (context, appChild) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: appChild!,
            ),
      home: ServiceOrderDetailsPage(
        orderId: 1001,
        initialSection: initialSection,
        photoCapture: photoCapture,
      ),
    ),
  );
}

Future<FakeServiceOrderRepository> _pumpOrderPage(
  WidgetTester tester,
  ServiceOrder order,
) async {
  configureDesktopTestViewport(tester, size: const Size(1440, 1080));
  final repo = FakeServiceOrderRepository()
    ..onSearchAccessories = (_, _) async =>
        const Ok(AccessoriesResult(results: [], suggestions: []));
  repo.onGetStatistics = () async => Ok(makeDeviceStatistics());
  repo.onGetById = (_) async => Ok(order);
  await tester.pumpWidget(_orderPageApp(repo));
  await tester.pumpAndSettle();
  return repo;
}

List<Map<String, dynamic>> _capturePatches(
  FakeServiceOrderRepository repo,
  ServiceOrder order,
) {
  final bodies = <Map<String, dynamic>>[];
  repo.onUpdate = (_, input) async {
    bodies.add(input.toJson());
    return Ok(order);
  };
  return bodies;
}

List<DateTime> _captureDepartureCalls(
  FakeServiceOrderRepository repo,
  ServiceOrder order,
) {
  final calls = <DateTime>[];
  repo.onCorrectDepartureDate = (_, date) async {
    calls.add(date);
    return Ok(order);
  };
  return calls;
}

Future<void> _startEditing(WidgetTester tester) async {
  final edit = find.bySemanticsIdentifier('orderDetails.edit');
  await tester.ensureVisible(edit);
  await tester.tap(edit);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  final save = find.bySemanticsIdentifier('orderDetails.save');
  await tester.ensureVisible(save);
  await tester.tap(save);
  await tester.pumpAndSettle();
}

final _entryDay = DateTime(2026, 3, 10, 9, 56, 12, 345, 678);

Finder _departureField() =>
    find.bySemanticsIdentifier('orderDetails.departureDate');

Finder _fieldIn(String identifier) => find.descendant(
  of: find.bySemanticsIdentifier(identifier),
  matching: find.byType(TextField),
);

/// Abre o seletor pelo [field], escolhe o [day] do mês exibido e confirma.
Future<void> _pickDay(
  WidgetTester tester,
  Finder field,
  int day, {
  String confirmText = 'OK',
}) async {
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.text('$day'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(confirmText));
  await tester.pumpAndSettle();
}
