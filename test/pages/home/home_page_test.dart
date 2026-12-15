import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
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
import 'package:flutter_workshop_front/services/update/update_service.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../support/app_dependencies_with.dart';
import '../../support/fakes/fake_service_order_repositories.dart';
import '../../support/http/stub_http_client_adapter.dart';
import '../../support/widget_test_harness.dart';
import '../../support/fixtures/service_order_fixture.dart';

void main() {
  group('HomePage — aviso de atualização', () {
    Future<void> pumpOnAndroid(
      WidgetTester tester, {
      required List<String> assetNames,
    }) async {
      final orderRepo = FakeServiceOrderRepository()
        ..onGetStatistics = (() async => const Err(NetworkFailure()))
        ..onList = ((_) async => Ok(buildPage([])));
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onFindDuplicateCandidates = (_, _) async =>
            Ok(buildPage([], totalElements: 0));
      final updateService = UpdateService(
        dio: testDio(
          StubHttpClientAdapter.json(
            data: {
              'tag_name': 'v2.7.0',
              'body': 'Notas',
              'published_at': '2026-12-15T12:00:00Z',
              'html_url': 'https://example.com/release',
              'assets': [
                for (final name in assetNames)
                  {
                    'name': name,
                    'browser_download_url': 'https://example.com/$name',
                    'digest': 'sha256:${'a' * 64}',
                  },
              ],
            },
          ),
        ),
        feedUrl: 'https://example.com/latest.json',
        isAndroid: true,
        packageInfoLoader: () async => PackageInfo(
          appName: 'Workshop App',
          packageName: 'workshop',
          version: '2.6.0',
          buildNumber: '1',
        ),
      );

      await pumpAppWidget(
        tester,
        MultiProvider(
          providers: [
            Provider<AppDependencies?>.value(
              value: appDependenciesWith(updateService),
            ),
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<CustomerDeviceRepository>.value(value: deviceRepo),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: const HomePage(),
        ),
        surfaceSize: const Size(390, 844),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    }

    testWidgets('no Android, oferece a versão nova que tem .apk', (
      tester,
    ) async {
      await pumpOnAndroid(tester, assetNames: ['Setup.exe', 'App.apk']);

      expect(find.text('Atualização Disponível'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('updateDialog.download'),
        findsOneWidget,
      );
    });

    testWidgets('no Android, não avisa sobre versão sem .apk', (tester) async {
      await pumpOnAndroid(tester, assetNames: ['Setup.exe']);

      expect(find.text('Atualização Disponível'), findsNothing);
    });
  });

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
        ..onGetStatistics = (() async =>
            Ok(_statistics(operationalAlerts: const OperationalAlerts())))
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

    testWidgets(
      'mobile 390px: shell com 4 abas, sem AppBar/busca/banner, KPIs 2x2 e FAB Nova OS',
      (tester) async {
        final orderRepo = _homeOrderRepo();
        final deviceRepo = FakeCustomerDeviceRepository()
          ..onFindDuplicateCandidates = (_, _) async =>
              Ok(buildPage([buildDuplicateCandidateGroup()], totalElements: 2));

        await _pumpRoutedHome(
          tester,
          orderRepo: orderRepo,
          deviceRepo: deviceRepo,
          size: const Size(390, 844),
        );

        expect(find.byType(AppBar), findsNothing);
        expect(find.bySemanticsIdentifier('home.search'), findsNothing);
        expect(find.text('Início'), findsOneWidget);
        expect(find.bySemanticsIdentifier('drawer.home'), findsOneWidget);
        expect(find.bySemanticsIdentifier('drawer.orders'), findsOneWidget);
        expect(find.bySemanticsIdentifier('drawer.customers'), findsOneWidget);
        expect(find.bySemanticsIdentifier('drawer.more'), findsOneWidget);

        // Sem banner de duplicados no mobile (M1b), mesmo com grupos pendentes.
        expect(
          find.textContaining('aparelhos possivelmente duplicados'),
          findsNothing,
        );
        expect(
          find.bySemanticsIdentifier('home.duplicatesReview'),
          findsNothing,
        );

        // 4 KPIs em grade 2x2.
        final open = tester.getTopLeft(
          find.bySemanticsIdentifier('home.stat.open'),
        );
        final attention = tester.getTopLeft(
          find.bySemanticsIdentifier('home.stat.attention'),
        );
        final ready = tester.getTopLeft(
          find.bySemanticsIdentifier('home.stat.ready'),
        );
        final closed = tester.getTopLeft(
          find.bySemanticsIdentifier('home.stat.closed'),
        );
        expect(attention.dy, closeTo(open.dy, 0.5));
        expect(attention.dx, greaterThan(open.dx));
        expect(ready.dy, greaterThan(open.dy));
        expect(closed.dy, closeTo(ready.dy, 0.5));
        expect(find.text('OS Recentes'), findsOneWidget);
        expect(find.text('Alertas operacionais'), findsOneWidget);

        // Nova OS em FAB acima da barra inferior.
        final fab = find.bySemanticsIdentifier('home.newOrder');
        expect(fab, findsOneWidget);
        expect(find.text('Nova OS'), findsNothing);
        final navTop = tester
            .getRect(find.bySemanticsIdentifier('drawer.more'))
            .top;
        expect(tester.getRect(fab).bottom, lessThanOrEqualTo(navTop));

        await tester.tap(fab);
        await tester.pumpAndSettle();
        expect(find.text('nova os'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('mobile 390px: estados vazio e de erro seguem o DS', (
      tester,
    ) async {
      final orderRepo = FakeServiceOrderRepository()
        ..onGetStatistics = (() async =>
            Ok(_statistics(operationalAlerts: const OperationalAlerts())))
        ..onList = ((_) async => Ok(buildPage([])));
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onFindDuplicateCandidates = (_, _) async =>
            Ok(buildPage([buildDuplicateCandidateGroup()], totalElements: 2));

      await _pumpRoutedHome(
        tester,
        orderRepo: orderRepo,
        deviceRepo: deviceRepo,
        size: const Size(390, 844),
      );
      expect(find.text('Nenhuma OS recente encontrada'), findsOneWidget);
      expect(find.text('Tudo em dia'), findsOneWidget);
      expect(
        find.textContaining('aparelhos possivelmente duplicados'),
        findsNothing,
      );

      orderRepo.onGetStatistics = () async => const Err(NetworkFailure());
      await _pumpRoutedHome(
        tester,
        orderRepo: orderRepo,
        deviceRepo: deviceRepo,
        size: const Size(390, 844),
      );
      expect(find.bySemanticsIdentifier('home.stats.retry'), findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);
      expect(
        find.textContaining('aparelhos possivelmente duplicados'),
        findsNothing,
      );
    });

    for (final scale in const [1.0, 1.3]) {
      testWidgets('mobile 390x844 sem overflow com fonte ${scale}x', (
        tester,
      ) async {
        await _pumpRoutedHome(
          tester,
          orderRepo: _homeOrderRepo(),
          deviceRepo: FakeCustomerDeviceRepository()
            ..onFindDuplicateCandidates = (_, _) async =>
                Ok(buildPage([], totalElements: 0)),
          size: const Size(390, 844),
          textScaler: TextScaler.linear(scale),
        );

        expect(find.bySemanticsIdentifier('home.stat.open'), findsOneWidget);
        expect(find.bySemanticsIdentifier('home.newOrder'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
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

Future<void> _pumpRoutedHome(
  WidgetTester tester, {
  required FakeServiceOrderRepository orderRepo,
  required FakeCustomerDeviceRepository deviceRepo,
  required Size size,
  TextScaler? textScaler,
}) async {
  configureDesktopTestViewport(tester, size: size);
  final router = GoRouter(
    initialLocation: HomePage.route,
    routes: [
      GoRoute(
        path: HomePage.route,
        name: HomePage.route,
        builder: (_, _) => const HomePage(),
      ),
      GoRoute(
        path: '/service-orders/new',
        name: 'new_service_order',
        builder: (_, _) => const Scaffold(body: Text('nova os')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ServiceOrderRepository>.value(value: orderRepo),
        Provider<CustomerDeviceRepository>.value(value: deviceRepo),
        ChangeNotifierProvider(create: (_) => WsDrawerController()),
      ],
      child: MaterialApp.router(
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
