import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/home/widgets/duplicates_hygiene_banner.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../support/fakes/fake_service_order_repositories.dart';
import '../../support/widget_test_harness.dart';
import '../../support/fixtures/service_order_fixture.dart';

void main() {
  group('HomePage', () {
    testWidgets(
      'renders header, search, duplicate banner, 4 stats, recent cards and alerts',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1080);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onGetStatistics = () async => Ok(
          _statistics(
            novo: 2,
            aguardando: 1,
            emAndamento: 4,
            aprovado: 2,
            naoAprovado: 1,
            pronto: 3,
            entregueTotal: 10,
            entregueLastMonth: 4,
            descartadoTotal: 1,
            descartadoLastMonth: 0,
            revisao: 2,
            urgente: 1,
            operationalAlerts: const OperationalAlerts(),
          ),
        );
        orderRepo.onList = (query) async {
          if (_isOverlapQuery(query)) {
            return Ok(buildPage(const [], size: 1, last: true));
          }
          return Ok(
            buildPage([
              buildServiceOrderSummary(
                id: 1001,
                problem: 'Sem som',
                status: StatusEnum.newDevice,
                entryDate: DateTime(2026, 12, 6, 15, 36),
              ),
            ]),
          );
        };

        final deviceRepo = FakeCustomerDeviceRepository();
        deviceRepo.onFindDuplicateCandidates = (_, _) async =>
            Ok(buildPage([buildDuplicateCandidateGroup()], totalElements: 2));

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ServiceOrderRepository>.value(value: orderRepo),
              Provider<CustomerDeviceRepository>.value(value: deviceRepo),
              ChangeNotifierProvider(create: (_) => WsDrawerController()),
            ],
            child: const MaterialApp(home: HomePage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Início'), findsWidgets);
        expect(
          find.text('Resumo das ordens de serviço e pendências da oficina'),
          findsOneWidget,
        );
        expect(find.bySemanticsIdentifier('home.search'), findsOneWidget);
        expect(
          find.text('2 grupos de aparelhos possivelmente duplicados'),
          findsOneWidget,
        );
        expect(find.text('Em aberto'), findsOneWidget);
        expect(find.text('Precisam de atenção'), findsOneWidget);
        expect(find.text('Prontos para entrega'), findsOneWidget);
        expect(find.text('Encerradas em 30 dias'), findsOneWidget);
        expect(find.text('OS Recentes'), findsOneWidget);
        expect(find.text('Alertas operacionais'), findsOneWidget);
        expect(find.text('Tudo em dia'), findsOneWidget);

        // WsOrderCard: OS-1001 sem código AP.
        expect(find.text('OS-1001'), findsOneWidget);
        expect(find.textContaining('AP-'), findsNothing);
        expect(find.text('Sem som'), findsOneWidget);
      },
    );

    testWidgets(
      'HomePage expõe home.stats.retry quando as estatísticas falham',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1080);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onGetStatistics = () async => const Err(NetworkFailure());
        orderRepo.onList = (_) async => Ok(buildPage([]));

        final deviceRepo = FakeCustomerDeviceRepository()
          ..onFindDuplicateCandidates = (_, _) async =>
              Ok(buildPage([], totalElements: 0));

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ServiceOrderRepository>.value(value: orderRepo),
              Provider<CustomerDeviceRepository>.value(value: deviceRepo),
              ChangeNotifierProvider(create: (_) => WsDrawerController()),
            ],
            child: const MaterialApp(home: HomePage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.bySemanticsIdentifier('home.stats.retry'), findsOneWidget);
        expect(find.text('Tentar novamente'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('home.duplicatesReview'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'HomePage exibe os alertas operacionais quando a API os envia',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1080);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onGetStatistics = () async => Ok(
          _statistics(
            aguardando: 1,
            pronto: 3,
            operationalAlerts: const OperationalAlerts(
              readyAwaitingPickupCount: 3,
              withoutContactCount: 1,
              withoutContactWaitingCount: 1,
              withoutContactNotApprovedCount: 0,
            ),
          ),
        );
        orderRepo.onList = (_) async => Ok(buildPage([]));

        final deviceRepo = FakeCustomerDeviceRepository()
          ..onFindDuplicateCandidates = (_, _) async =>
              Ok(buildPage([], totalElements: 0));

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ServiceOrderRepository>.value(value: orderRepo),
              Provider<CustomerDeviceRepository>.value(value: deviceRepo),
              ChangeNotifierProvider(create: (_) => WsDrawerController()),
            ],
            child: const MaterialApp(home: HomePage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Alertas operacionais'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('home.alert.readyAwaitingPickup'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('home.alert.withoutContact'),
          findsOneWidget,
        );
        expect(find.text('Prontos para retirada'), findsOneWidget);
        expect(find.text('Sem retirada há mais de 7 dias'), findsOneWidget);
        expect(find.text('Sem retorno ao cliente'), findsOneWidget);
        expect(find.text('Tudo em dia'), findsNothing);
      },
    );

    testWidgets('estado vazio não mostra banner e mostra OS Recentes vazio', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final orderRepo = FakeServiceOrderRepository()
        ..onGetStatistics = (() async => Ok(_statistics()))
        ..onList = ((_) async => Ok(buildPage([])));
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onFindDuplicateCandidates = (_, _) async =>
            Ok(buildPage([], totalElements: 0));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<CustomerDeviceRepository>.value(value: deviceRepo),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('home.duplicatesReview'), findsNothing);
      expect(find.text('Nenhuma OS recente encontrada'), findsOneWidget);
      expect(find.text('Em aberto'), findsOneWidget);
    });

    testWidgets(
      'Enter com termo não vazio navega para Ordens de serviço com q trimado',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1080);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        ServiceOrderQuery? received;
        final router = GoRouter(
          initialLocation: HomePage.route,
          routes: [
            GoRoute(
              path: HomePage.route,
              name: HomePage.route,
              builder: (_, _) => const HomePage(),
            ),
            GoRoute(
              path: '/service-orders',
              name: 'service_orders_list',
              builder: (_, state) {
                received = state.extra as ServiceOrderQuery?;
                return Scaffold(body: Text('list q=${received?.q ?? ''}'));
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ServiceOrderRepository>.value(value: _homeOrderRepo()),
              Provider<CustomerDeviceRepository>.value(
                value: FakeCustomerDeviceRepository()
                  ..onFindDuplicateCandidates = (_, _) async =>
                      Ok(buildPage([], totalElements: 0)),
              ),
              ChangeNotifierProvider(create: (_) => WsDrawerController()),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.bySemanticsIdentifier('home.search'),
          '  OS-12 ',
        );
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();

        expect(received, isNotNull);
        expect(received!.q, 'OS-12');
        expect(find.text('list q=OS-12'), findsOneWidget);
      },
    );

    testWidgets('Enter vazio ou só espaços não navega', (tester) async {
      tester.view.physicalSize = const Size(1440, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      ServiceOrderQuery? received;
      final router = GoRouter(
        initialLocation: HomePage.route,
        routes: [
          GoRoute(
            path: HomePage.route,
            name: HomePage.route,
            builder: (_, _) => const HomePage(),
          ),
          GoRoute(
            path: '/service-orders',
            name: 'service_orders_list',
            builder: (_, state) {
              received = state.extra as ServiceOrderQuery?;
              return const Scaffold(body: Text('list'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: _homeOrderRepo()),
            Provider<CustomerDeviceRepository>.value(
              value: FakeCustomerDeviceRepository()
                ..onFindDuplicateCandidates = (_, _) async =>
                    Ok(buildPage([], totalElements: 0)),
            ),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final search = find.bySemanticsIdentifier('home.search');
      await tester.enterText(search, '   ');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(received, isNull);
      expect(find.text('Início'), findsWidgets);
    });

    testWidgets('em 390px não há barra de busca nem overflow', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final orderRepo = _homeOrderRepo();
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onFindDuplicateCandidates = (_, _) async =>
            Ok(buildPage([buildDuplicateCandidateGroup()], totalElements: 2));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<CustomerDeviceRepository>.value(value: deviceRepo),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('home.search'), findsNothing);
      expect(find.text('Nova OS'), findsOneWidget);
      expect(
        find.text('2 grupos de aparelhos possivelmente duplicados'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
  group('DuplicatesHygieneBanner', () {
    testWidgets('usa singular com 1 grupo e dispara a revisão', (tester) async {
      var reviewed = false;
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: DuplicatesHygieneBanner(
              pendingCount: 1,
              onReview: () => reviewed = true,
            ),
          ),
        ),
        surfaceSize: const Size(1440, 1080),
      );

      expect(
        find.text('1 grupo de aparelhos possivelmente duplicado'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Revise e unifique cadastros repetidos para manter o histórico '
          'completo de cada aparelho.',
        ),
        findsOneWidget,
      );
      expect(find.text('Revisar duplicados'), findsOneWidget);

      await tester.tap(find.bySemanticsIdentifier('home.duplicatesReview'));
      await tester.pump();
      expect(reviewed, isTrue);
    });

    testWidgets('usa plural com 2+ grupos', (tester) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: DuplicatesHygieneBanner(pendingCount: 3, onReview: () {}),
          ),
        ),
        surfaceSize: const Size(1440, 1080),
      );

      expect(
        find.text('3 grupos de aparelhos possivelmente duplicados'),
        findsOneWidget,
      );
    });

    testWidgets('empilha em 390px sem overflow', (tester) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: DuplicatesHygieneBanner(pendingCount: 2, onReview: () {}),
          ),
        ),
        surfaceSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
    });
  });
}

bool _isOverlapQuery(ServiceOrderQuery query) =>
    query.urgency == true && query.revision == true;

FakeServiceOrderRepository _homeOrderRepo() {
  final orderRepo = FakeServiceOrderRepository();
  orderRepo.onGetStatistics = () async => Ok(
    _statistics(
      novo: 1,
      emAndamento: 1,
      aguardando: 1,
      aprovado: 1,
      naoAprovado: 0,
      pronto: 0,
      entregueLastMonth: 1,
      descartadoLastMonth: 1,
      revisao: 1,
      urgente: 1,
      operationalAlerts: const OperationalAlerts(
        readyAwaitingPickupCount: 1,
        withoutContactCount: 0,
        withoutContactWaitingCount: 0,
        withoutContactNotApprovedCount: 0,
      ),
    ),
  );
  orderRepo.onList = (query) async {
    if (_isOverlapQuery(query)) {
      return Ok(buildPage(const [], size: 1, last: true));
    }
    return Ok(
      buildPage([
        buildServiceOrderSummary(
          id: 1001,
          type: 'Celular',
          brand: 'Samsung',
          model: 'Galaxy S23',
          problem: 'Tela trincada após queda muito longa para testar o limite',
          customerName: 'Ana Beatriz Silva de Albuquerque Nascimento',
          entryDate: DateTime(2026, 12, 6, 15, 36),
          status: StatusEnum.waitingApproval,
          urgency: true,
          revision: true,
        ),
      ]),
    );
  };
  return orderRepo;
}

DeviceStatistics _statistics({
  int novo = 0,
  int aguardando = 0,
  int emAndamento = 0,
  int aprovado = 0,
  int naoAprovado = 0,
  int pronto = 0,
  int entregueTotal = 0,
  int entregueLastMonth = 0,
  int descartadoTotal = 0,
  int descartadoLastMonth = 0,
  int revisao = 0,
  int urgente = 0,
  OperationalAlerts? operationalAlerts,
}) {
  StatisticsCount count(int total, [int lastMonth = 0]) =>
      StatisticsCount(total: total, lastMonth: lastMonth);
  return DeviceStatistics(
    novo: count(novo),
    aguardando: count(aguardando),
    emAndamento: count(emAndamento),
    aprovado: count(aprovado),
    naoAprovado: count(naoAprovado),
    pronto: count(pronto),
    entregue: count(entregueTotal, entregueLastMonth),
    descartado: count(descartadoTotal, descartadoLastMonth),
    revisao: count(revisao),
    urgente: count(urgente),
    lastViewedDevices: const [],
    operationalAlerts: operationalAlerts,
  );
}
