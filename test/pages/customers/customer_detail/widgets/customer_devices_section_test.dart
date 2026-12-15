import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/route/ws_route_observer.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_detail.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/service_order/create_service_order_input.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_devices_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../support/fakes/fake_catalog_repository.dart';
import '../../../../support/fakes/fake_customer_repository.dart';
import '../../../../support/fakes/fake_service_order_repositories.dart';
import '../../../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../../../support/fixtures/customer_fixture.dart';
import '../../../../support/fixtures/device_statistics_fixture.dart';
import '../../../../support/fixtures/notification_template_fixture.dart';
import '../../../../support/fixtures/service_order_fixture.dart';
import '../../../../support/widget_test_harness.dart';

Widget _wrap(FakeCustomerDeviceRepository repo) =>
    Provider<CustomerDeviceRepository>.value(
      value: repo,
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CustomerDevicesSection(customerId: 10),
          ),
        ),
      ),
    );

void main() {
  _newOrderRedirectTests();

  testWidgets(
    'CustomerDevicesSection renders physical devices, duplicate chip, and last order',
    (tester) async {
      final repo = FakeCustomerDeviceRepository();
      repo.onListByCustomer = (_) async => Ok([
        buildCustomerDeviceSummary(
          id: 501,
          label: 'TV da sala',
          duplicateCandidateIds: const [502],
          lastOrder: CustomerDeviceOrderSummary(
            id: 1001,
            status: StatusEnum.ready,
            entryDate: DateTime(2026, 11, 20, 10, 0),
            problem: 'Sem imagem',
            budgetFee: const Money.fromCents(5000),
            serviceValue: const Money.fromCents(15000),
            revision: false,
            urgency: false,
          ),
        ),
      ]);

      await tester.pumpWidget(_wrap(repo));
      await tester.pumpAndSettle();

      expect(find.text('Aparelhos do Cliente'), findsOneWidget);
      expect(find.text('AP-501'), findsOneWidget);
      expect(find.text('Identificação: TV da sala'), findsOneWidget);
      expect(find.textContaining('possível(is) duplicado(s)'), findsOneWidget);
      expect(find.text('Sem imagem'), findsOneWidget);
    },
  );

  group('aviso de duplicados', () {
    testWidgets(
      'pular o grupo dispensa o chip na sessão em vez de cair no fallback',
      (tester) async {
        configureDesktopTestViewport(tester, size: const Size(1440, 1200));

        final repo = FakeCustomerDeviceRepository();
        repo.onListByCustomer = (_) async => Ok([
          buildCustomerDeviceSummary(id: 12, duplicateCandidateIds: const [13]),
          buildCustomerDeviceSummary(id: 13, duplicateCandidateIds: const [12]),
        ]);

        await tester.pumpWidget(_wrap(repo));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('customerDetail.duplicatesChip'),
          findsOneWidget,
        );

        await tester.tap(
          find.bySemanticsIdentifier('customerDetail.duplicatesChip'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Possíveis duplicados'), findsOneWidget);

        await tester.tap(
          find.bySemanticsIdentifier(
            'customerDetail.dismissDuplicatesButton.AP-12',
          ),
        );
        await tester.pumpAndSettle();

        // `duplicateDevicesCount` continua > 0, mas o aviso dispensado não pode
        // reaparecer como chip de contagem na mesma sessão.
        expect(
          find.bySemanticsIdentifier('customerDetail.duplicatesChip'),
          findsNothing,
        );
        expect(find.textContaining('possível(is) duplicado(s)'), findsNothing);
      },
    );

    testWidgets('fallback de contagem aparece sem grupos locais', (
      tester,
    ) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1200));

      final repo = FakeCustomerDeviceRepository();
      // Candidato aponta para um aparelho que não está na lista do cliente:
      // não há grupo para o diálogo, só a contagem devolvida pela API.
      repo.onListByCustomer = (_) async => Ok([
        buildCustomerDeviceSummary(id: 21, duplicateCandidateIds: const [999]),
      ]);

      await tester.pumpWidget(_wrap(repo));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('customerDetail.duplicatesChip'),
        findsOneWidget,
      );
      expect(find.textContaining('possível(is) duplicado(s)'), findsOneWidget);
    });
  });

  testWidgets('falha ao unificar aparelhos mostra erro na tela (R54)', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1200));

    final repo = FakeCustomerDeviceRepository();
    repo.onListByCustomer = (_) async => Ok([
      buildCustomerDeviceSummary(id: 12, duplicateCandidateIds: const [13]),
      buildCustomerDeviceSummary(id: 13, duplicateCandidateIds: const [12]),
    ]);
    // É o que o `ApiClient` entrega num 502: o interceptor já mostrou o toast
    // global, então o controller não publica outra mensagem (`emitFailure`).
    repo.onMerge = (_, _) async =>
        const Err(ServerFailure(statusCode: 502, shownGlobally: true));

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('possível duplicado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unificar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar unificação'));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('customerDetail.mergeError'),
      findsOneWidget,
    );
    expect(
      find.text('Não foi possível unificar os aparelhos. Tente novamente.'),
      findsOneWidget,
    );
    // A falha preserva os dois aparelhos na lista.
    expect(find.text('AP-12'), findsOneWidget);
    expect(find.text('AP-13'), findsOneWidget);
  });

  testWidgets('expande histórico: mostra carregando e depois as OS', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1200));
    final pending = Completer<Result<CustomerDeviceDetail>>();
    final repo = FakeCustomerDeviceRepository();
    repo.onListByCustomer = (_) async => Ok([
      buildCustomerDeviceSummary(id: 501, code: 'AP-501', orderCount: 2),
    ]);
    repo.onGetById = (_) => pending.future;

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(
      find.bySemanticsIdentifier('customerDetail.device.AP-501.toggleExpand'),
    );
    await tester.pump();

    expect(find.text('Histórico completo de OS (2)'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Histórico'), findsNothing);
    expect(find.text('Recolher'), findsOneWidget);

    pending.complete(
      Ok(
        buildCustomerDeviceDetail(
          id: 501,
          orders: [
            CustomerDeviceOrderSummary(
              id: 1001,
              status: StatusEnum.ready,
              entryDate: DateTime(2026, 11, 20, 10),
              problem: 'Não liga após queda de energia',
              budgetFee: const Money.fromCents(5000),
              serviceValue: const Money.fromCents(28000),
              revision: false,
              urgency: true,
            ),
            CustomerDeviceOrderSummary(
              id: 912,
              status: StatusEnum.delivered,
              entryDate: DateTime(2026, 8, 12, 9),
              departureDate: DateTime(2026, 8, 14, 17),
              problem: 'Troca de barra de LED',
              budgetFee: Money.zero,
              serviceValue: const Money.fromCents(42000),
              revision: false,
              urgency: false,
              inWarranty: true,
              warrantyDays: 90,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Histórico completo de OS (2)'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('customerDetail.orderItem.1001'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('customerDetail.orderItem.912'),
      findsOneWidget,
    );
    expect(find.text('Garantia 90d ativa'), findsOneWidget);
  });

  testWidgets('falha ao carregar histórico mostra faixa e retry recarrega', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1200));
    var calls = 0;
    final repo = FakeCustomerDeviceRepository();
    repo.onListByCustomer = (_) async => Ok([
      buildCustomerDeviceSummary(id: 501, code: 'AP-501', orderCount: 1),
    ]);
    repo.onGetById = (id) async {
      calls++;
      if (calls == 1) {
        return const Err(NetworkFailure(shownGlobally: true));
      }
      return Ok(
        buildCustomerDeviceDetail(
          id: id,
          orders: [
            CustomerDeviceOrderSummary(
              id: 1001,
              status: StatusEnum.ready,
              entryDate: DateTime(2026, 11, 20, 10),
              problem: 'Não liga',
              budgetFee: Money.zero,
              serviceValue: const Money.fromCents(12000),
              revision: false,
              urgency: false,
            ),
          ],
        ),
      );
    };

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(
      find.bySemanticsIdentifier('customerDetail.device.AP-501.toggleExpand'),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('customerDetail.device.AP-501.historyError'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Não foi possível carregar o histórico completo de OS do aparelho.',
      ),
      findsOneWidget,
    );
    expect(find.text('Histórico completo de OS (1)'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('customerDetail.orderItem.1001'),
      findsNothing,
    );

    await tester.tap(
      find.bySemanticsIdentifier('customerDetail.device.AP-501.retryHistory'),
    );
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(
      find.bySemanticsIdentifier('customerDetail.device.AP-501.historyError'),
      findsNothing,
    );
    expect(
      find.bySemanticsIdentifier('customerDetail.orderItem.1001'),
      findsOneWidget,
    );
  });

  testWidgets('aparelhos vazios mostra estado vazio do DS', (tester) async {
    final repo = FakeCustomerDeviceRepository();
    repo.onListByCustomer = (_) async => const Ok([]);

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(
      find.text('Nenhum aparelho cadastrado para este cliente.'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('customerDetail.newOrderButton'),
      findsOneWidget,
    );
  });

  testWidgets('falha ao carregar aparelhos mostra erro com retry', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1200));
    var calls = 0;
    final repo = FakeCustomerDeviceRepository();
    repo.onListByCustomer = (_) async {
      calls++;
      if (calls == 1) {
        return const Err(NetworkFailure(shownGlobally: true));
      }
      return Ok([buildCustomerDeviceSummary(id: 501, code: 'AP-501')]);
    };

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('customerDetail.devicesError'),
      findsOneWidget,
    );
    expect(
      find.text('Não foi possível carregar os aparelhos do cliente.'),
      findsOneWidget,
    );
    expect(
      find.text('Nenhum aparelho cadastrado para este cliente.'),
      findsNothing,
    );

    await tester.tap(
      find.bySemanticsIdentifier('customerDetail.devices.retry'),
    );
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('AP-501'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('customerDetail.devicesError'),
      findsNothing,
    );
  });

  testWidgets('unificar escolhe o destino e recarrega o histórico dele', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1400));
    var merged = false;
    int? targetId;
    List<int>? sourceIds;
    final repo = FakeCustomerDeviceRepository();
    repo.onListByCustomer = (_) async => Ok([
      buildCustomerDeviceSummary(
        id: 501,
        code: 'AP-501',
        label: 'Sala',
        duplicateCandidateIds: const [502],
      ),
      if (!merged)
        buildCustomerDeviceSummary(
          id: 502,
          code: 'AP-502',
          serialNumber: 'SN-1',
          duplicateCandidateIds: const [501],
        ),
    ]);
    repo.onMerge = (target, input) async {
      merged = true;
      targetId = target;
      sourceIds = input.sourceIds;
      return Ok(buildCustomerDeviceDetail(id: target));
    };
    repo.onGetById = (id) async => Ok(
      buildCustomerDeviceDetail(
        id: id,
        orders: [
          CustomerDeviceOrderSummary(
            id: 1001,
            status: StatusEnum.ready,
            entryDate: DateTime(2026, 11, 20, 10),
            problem: 'Não liga',
            budgetFee: Money.zero,
            serviceValue: const Money.fromCents(12000),
            revision: false,
            urgency: false,
          ),
        ],
      ),
    );

    await tester.pumpWidget(_wrap(repo));
    await tester.pumpAndSettle();

    await tester.tap(
      find.bySemanticsIdentifier('customerDetail.duplicatesChip'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Possíveis duplicados'), findsOneWidget);

    await tester.tap(
      find.bySemanticsIdentifier('customerDetail.unifyButton.AP-501'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unificar aparelhos físicos'), findsOneWidget);

    await tester.tap(find.bySemanticsIdentifier('customerDetail.unifyConfirm'));
    await tester.pumpAndSettle();

    expect(targetId, 501);
    expect(sourceIds, [502]);
    expect(find.text('AP-502'), findsNothing);
    expect(
      find.bySemanticsIdentifier('customerDetail.orderItem.1001'),
      findsOneWidget,
    );
  });
}

/// WORKS-20: o "Clonar Aparelho" do card cadastra o novo aparelho físico e
/// encadeia na Nova OS com cliente e aparelho já preenchidos, direto nos dados
/// da OS (sem modal duplicado), e os recursos nativos da página — WhatsApp e
/// ciclo médio — seguem disponíveis.
void _newOrderRedirectTests() {
  testWidgets('Clonar Aparelho encadeia na Nova OS já contextualizada', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1600));

    var cloneCreated = false;
    final deviceRepo = FakeCustomerDeviceRepository()
      ..onCreate = (input) async {
        cloneCreated = true;
        return Ok(
          buildCustomerDeviceDetail(id: 601, customerId: input.customerId),
        );
      }
      ..onListByCustomer = (customerId) async => Ok([
        buildCustomerDeviceSummary(id: 501, customerId: customerId),
        if (cloneCreated)
          buildCustomerDeviceSummary(id: 601, customerId: customerId),
      ]);
    CreateServiceOrderInput? sent;
    final orderRepo = FakeServiceOrderRepository();
    orderRepo.onSearchAccessories = (_, _) async =>
        const Ok(AccessoriesResult(results: [], suggestions: []));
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
    orderRepo.onGetNotificationTemplate = (key) async =>
        Ok(buildNotificationTemplate(key: key, enabled: true));
    orderRepo.onOpen = (input, _) async {
      sent = input;
      return Ok(buildServiceOrder(id: 2002));
    };
    final customerRepo = FakeCustomerRepository(
      onGetCustomer: (customerId) async => Ok(
        makeCustomerModel(
          customerId: customerId,
          phones: [
            PhoneModel(idCellphone: 1, number: '11999990000', main: true),
          ],
        ),
      ),
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(
            body: SingleChildScrollView(
              child: CustomerDevicesSection(customerId: 10),
            ),
          ),
        ),
        GoRoute(
          // Mesmo path/name da rota real em app_route.dart.
          path: '/service-orders/new',
          name: NewServiceOrderPage.route,
          builder: (context, state) => NewServiceOrderPage(
            customerId: NewServiceOrderPage.customerIdFrom(state.uri),
            customerDeviceId: NewServiceOrderPage.customerDeviceIdFrom(
              state.uri,
            ),
            startAtOrderStep: NewServiceOrderPage.startAtOrderStepFrom(
              state.uri,
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CustomerDeviceRepository>.value(value: deviceRepo),
          Provider<ServiceOrderRepository>.value(value: orderRepo),
          Provider<WhatsAppSessionRepository>.value(
            value: FakeWhatsAppSessionRepository(),
          ),
          Provider<CustomerRepository>.value(value: customerRepo),
          Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
          ChangeNotifierProvider(create: (_) => WsDrawerController()),
        ],
        child: MaterialApp.router(
          scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.bySemanticsIdentifier('customerDetail.device.AP-501.addSimilar'),
    );
    await tester.pumpAndSettle();

    // O card do aparelho não abre OS sozinho: só o clone fica no rodapé.
    expect(find.text('Clonar Aparelho'), findsWidgets);
    await tester.enterText(
      find.bySemanticsIdentifier('customerDetail.duplicateModal.label'),
      'Loja 2',
    );
    await tester.tap(
      find.bySemanticsIdentifier('customerDetail.duplicateModal.confirm'),
    );
    await tester.pumpAndSettle();

    // Sem passar pelo passo de escolher aparelho: já está nos dados da OS.
    expect(find.bySemanticsIdentifier('newOrder.deviceStep'), findsNothing);
    expect(find.bySemanticsIdentifier('newOrder.problemInput'), findsOneWidget);
    expect(find.textContaining('Maria Silva'), findsOneWidget);
    expect(find.textContaining('AP-601'), findsOneWidget);

    // Recursos nativos da Nova OS preservados.
    expect(
      find.bySemanticsIdentifier('newOrder.notifyCustomer'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('newOrder.repairCycle.deviceType'),
      findsOneWidget,
    );

    await tester.enterText(
      find.bySemanticsIdentifier('newOrder.problemInput'),
      'Não liga',
    );
    await tester.ensureVisible(
      find.bySemanticsIdentifier('newOrder.submitOrderButton'),
    );
    await tester.tap(find.bySemanticsIdentifier('newOrder.submitOrderButton'));
    await tester.pumpAndSettle();

    expect(sent?.customerDeviceId, 601);
  });

  testWidgets(
    'volta de outra rota recarrega o histórico do aparelho expandido',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1200));

      var detailCalls = 0;
      final repo = FakeCustomerDeviceRepository();
      repo.onListByCustomer = (_) async =>
          Ok([buildCustomerDeviceSummary(id: 501, orderCount: 2)]);
      repo.onGetById = (id) async {
        detailCalls++;
        return Ok(
          buildCustomerDeviceDetail(
            id: id,
            orders: [
              CustomerDeviceOrderSummary(
                id: 1001,
                status: StatusEnum.inProgress,
                entryDate: DateTime(2026, 12, 1),
                problem: 'Sem imagem',
                budgetFee: Money.zero,
                serviceValue: Money.zero,
                revision: false,
                urgency: false,
              ),
              CustomerDeviceOrderSummary(
                id: 1002,
                status: StatusEnum.inProgress,
                entryDate: DateTime(2026, 12, 2),
                problem: 'Não liga',
                budgetFee: Money.zero,
                serviceValue: Money.zero,
                revision: false,
                urgency: false,
              ),
            ],
          ),
        );
      };

      await tester.pumpWidget(
        Provider<CustomerDeviceRepository>.value(
          value: repo,
          child: MaterialApp(
            navigatorObservers: [wsRouteObserver],
            home: const Scaffold(
              body: SingleChildScrollView(
                child: CustomerDevicesSection(customerId: 10),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.bySemanticsIdentifier('customerDetail.device.AP-501.toggleExpand'),
      );
      await tester.pumpAndSettle();
      expect(detailCalls, 1);

      final state = tester.state<State<CustomerDevicesSection>>(
        find.byType(CustomerDevicesSection),
      );
      Navigator.of(state.context).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('outra tela')),
        ),
      );
      await tester.pumpAndSettle();
      Navigator.of(state.context).pop();
      await tester.pumpAndSettle();

      expect(detailCalls, 2);
    },
  );
}
