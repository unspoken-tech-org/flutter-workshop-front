import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/settings/settings_page.dart';
import 'package:flutter_workshop_front/pages/setup/setup_page.dart';
import 'package:flutter_workshop_front/services/auth/auth_service.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../support/fakes/fake_auth_service.dart';
import '../../support/in_memory_secure_key_value_store.dart';
import '../../support/widget_test_harness.dart';

Future<void> _pumpScaffoldRouter(WidgetTester tester, GoRouter router) async {
  configureDesktopTestViewport(tester, size: const Size(411, 891));
  await tester.pumpWidget(
    ChangeNotifierProvider(
      create: (_) => WsDrawerController(),
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

/// Grafo real de [AppDependencies], trocando só o [UpdateService].
AppDependencies dependenciesWith(UpdateService updateService) {
  final base = AppDependencies.create(
    AppConfig.fromValues(
      baseUrl: 'https://api.test',
      devApiKey: 'dev-key',
      isReleaseMode: false,
      isDebugMode: true,
    ),
    InMemorySecureKeyValueStore(),
  );
  return AppDependencies(
    config: base.config,
    storage: base.storage,
    authNotifier: base.authNotifier,
    authService: base.authService,
    fontScaleController: base.fontScaleController,
    serviceOrderRepository: base.serviceOrderRepository,
    serviceOrderPhotoRepository: base.serviceOrderPhotoRepository,
    customerDeviceRepository: base.customerDeviceRepository,
    customerRepository: base.customerRepository,
    catalogRepository: base.catalogRepository,
    notificationTemplateRepository: base.notificationTemplateRepository,
    whatsAppSessionRepository: base.whatsAppSessionRepository,
    updateService: updateService,
    uiMessages: base.uiMessages,
  );
}

GoRouter _rootRouter({Widget? home}) {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        name: HomePage.route,
        builder: (_, _) => home ?? const WsScaffold(child: Text('conteudo')),
      ),
      GoRoute(
        path: '/service-orders',
        name: 'service_orders_list',
        builder: (_, _) => const WsScaffold(child: Text('lista de ordens')),
      ),
      GoRoute(
        path: '/customers',
        name: 'all_customers',
        builder: (_, _) => const WsScaffold(child: Text('lista de clientes')),
      ),
      GoRoute(
        path: SettingsPage.route,
        name: SettingsPage.route,
        builder: (_, _) => const WsScaffold(child: Text('configuracoes')),
      ),
      GoRoute(
        path: SetupPage.route,
        name: SetupPage.route,
        builder: (_, _) => const Scaffold(body: Text('Setup')),
      ),
    ],
  );
}

Future<void> _pumpRootApp(
  WidgetTester tester, {
  required UpdateService updateService,
  Size surfaceSize = const Size(411, 891),
  double textScale = 1.0,
  AuthService? authService,
  GoRouter? router,
}) async {
  configureDesktopTestViewport(tester, size: surfaceSize);
  final deps = dependenciesWith(updateService);
  final appRouter = router ?? _rootRouter();
  addTearDown(appRouter.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AppDependencies>.value(value: deps),
        Provider<AuthService>.value(value: authService ?? deps.authService),
        ChangeNotifierProvider(create: (_) => WsDrawerController()),
      ],
      child: MaterialApp.router(
        routerConfig: appRouter,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Monta o scaffold e abre "Sistema e Conta" no desktop ou a folha "Mais" no
/// celular.
Future<void> openSystemMenu(
  WidgetTester tester, {
  required bool isAndroid,
  required Size surfaceSize,
  required double textScale,
}) async {
  await _pumpRootApp(
    tester,
    updateService: UpdateService(isAndroid: isAndroid),
    surfaceSize: surfaceSize,
    textScale: textScale,
  );
  if (surfaceSize.width < 800) {
    await tester.tap(find.bySemanticsIdentifier('drawer.more'));
  } else {
    await tester.tap(find.byTooltip('Sistema e Conta'));
  }
  await tester.pumpAndSettle();
}

List<String?> menuValues(List<PopupMenuEntry<String>> items) =>
    items.whereType<PopupMenuItem<String>>().map((item) => item.value).toList();

bool hasAdjacentDividers(List<PopupMenuEntry<String>> items) => [
  for (var i = 1; i < items.length; i++)
    if (items[i - 1] is PopupMenuDivider && items[i] is PopupMenuDivider) i,
].isNotEmpty;

void main() {
  group('WsScaffold — seta de voltar', () {
    testWidgets('volta pela pilha em tela sem PopScope bloqueado', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => context.push('/detalhe'),
                child: const Text('abrir'),
              ),
            ),
          ),
          GoRoute(
            path: '/detalhe',
            builder: (_, _) => const WsScaffold(child: Text('detalhe')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await _pumpScaffoldRouter(tester, router);
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      expect(find.text('detalhe'), findsOneWidget);

      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();

      expect(find.text('abrir'), findsOneWidget);
      expect(find.text('detalhe'), findsNothing);
    });

    testWidgets(
      'com PopScope que bloqueia, a seta avisa onPopInvoked e não sai da tela',
      (tester) async {
        final popCalls = <bool>[];
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => Scaffold(
                body: TextButton(
                  onPressed: () => context.push('/bloqueada'),
                  child: const Text('abrir'),
                ),
              ),
            ),
            GoRoute(
              path: '/bloqueada',
              builder: (_, _) => PopScope<Object?>(
                canPop: false,
                onPopInvokedWithResult: (didPop, _) => popCalls.add(didPop),
                child: const WsScaffold(child: Text('bloqueada')),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await _pumpScaffoldRouter(tester, router);
        await tester.tap(find.text('abrir'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Voltar'));
        await tester.pumpAndSettle();

        expect(popCalls, [false]);
        expect(find.text('bloqueada'), findsOneWidget);
      },
    );
  });

  group('WsScaffold mobile shell', () {
    testWidgets('abas raiz: 4 abas, sem AppBar e navegação entre abas', (
      tester,
    ) async {
      await _pumpRootApp(
        tester,
        updateService: UpdateService(isAndroid: false),
        surfaceSize: const Size(390, 844),
      );

      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Início'), findsOneWidget);
      expect(find.text('Ordens'), findsOneWidget);
      expect(find.text('Clientes'), findsOneWidget);
      expect(find.text('Mais'), findsOneWidget);
      expect(find.bySemanticsIdentifier('drawer.home'), findsOneWidget);
      expect(find.bySemanticsIdentifier('drawer.orders'), findsOneWidget);
      expect(find.bySemanticsIdentifier('drawer.customers'), findsOneWidget);
      expect(find.bySemanticsIdentifier('drawer.more'), findsOneWidget);

      await tester.tap(find.bySemanticsIdentifier('drawer.orders'));
      await tester.pumpAndSettle();
      expect(find.text('lista de ordens'), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.bySemanticsIdentifier('drawer.home'), findsOneWidget);

      await tester.tap(find.bySemanticsIdentifier('drawer.customers'));
      await tester.pumpAndSettle();
      expect(find.text('lista de clientes'), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
    });

    testWidgets(
      'trocar abas raiz na sidebar não empilha rotas e clicar na aba atual é no-op',
      (tester) async {
        final router = _rootRouter();
        await _pumpRootApp(
          tester,
          updateService: UpdateService(isAndroid: false),
          surfaceSize: const Size(1280, 900),
          router: router,
        );

        await tester.tap(find.bySemanticsIdentifier('drawer.orders'));
        await tester.pumpAndSettle();
        expect(find.text('lista de ordens'), findsOneWidget);
        expect(router.canPop(), isFalse);

        await tester.tap(find.bySemanticsIdentifier('drawer.orders'));
        await tester.pumpAndSettle();
        expect(find.text('lista de ordens'), findsOneWidget);
        expect(router.canPop(), isFalse);

        await tester.tap(find.bySemanticsIdentifier('drawer.customers'));
        await tester.pumpAndSettle();
        expect(find.text('lista de clientes'), findsOneWidget);
        expect(router.canPop(), isFalse);
      },
    );

    testWidgets('título e ações da tela entram na AppBar do mobile', (
      tester,
    ) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            name: 'service_order_details',
            builder: (_, _) => const WsScaffold(
              mobileTitle: WsMobileAppBarTitle('OS-0006', mono: true),
              mobileActions: [Text('ação')],
              child: Text('conteudo'),
            ),
          ),
        ],
      );
      await _pumpScaffoldRouter(tester, router);

      for (final text in ['OS-0006', 'ação']) {
        expect(
          find.descendant(of: find.byType(AppBar), matching: find.text(text)),
          findsOneWidget,
        );
      }
      expect(find.text('Detalhes da OS'), findsNothing);
    });

    testWidgets(
      'telas internas: AppBar com título + voltar e sem barra inferior',
      (tester) async {
        const internalRoutes = <(String, String)>[
          ('service_order_details', 'Detalhes da OS'),
          ('new_service_order', 'Nova OS'),
          ('customer_detail', 'Ficha do Cliente'),
          ('customer_register', 'Novo Cliente'),
          ('duplicate_merge', 'Unificação de Duplicados'),
          (SettingsPage.route, 'Configurações'),
        ];
        for (final (route, title) in internalRoutes) {
          final router = GoRouter(
            initialLocation: '/home',
            routes: [
              GoRoute(
                path: '/home',
                name: HomePage.route,
                builder: (context, _) => WsScaffold(
                  child: Center(
                    child: TextButton(
                      onPressed: () => context.pushNamed(route),
                      child: const Text('abrir tela interna'),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: '/interna',
                name: route,
                builder: (_, _) =>
                    const WsScaffold(child: Text('conteudo interno')),
              ),
            ],
          );
          await _pumpRootApp(
            tester,
            updateService: UpdateService(isAndroid: false),
            surfaceSize: const Size(390, 844),
            router: router,
          );

          await tester.tap(find.text('abrir tela interna'));
          await tester.pumpAndSettle();

          expect(find.byType(AppBar), findsOneWidget, reason: route);
          expect(find.text(title), findsOneWidget, reason: route);
          expect(
            find.bySemanticsIdentifier('navigation.back'),
            findsOneWidget,
            reason: route,
          );
          expect(find.bySemanticsIdentifier('drawer.home'), findsNothing);
          expect(find.text('conteudo interno'), findsOneWidget);

          await tester.tap(find.bySemanticsIdentifier('navigation.back'));
          await tester.pumpAndSettle();
          expect(find.text('abrir tela interna'), findsOneWidget);
        }
      },
    );

    testWidgets('folha "Mais" mostra marca, itens do app e não mostra logs', (
      tester,
    ) async {
      await _pumpRootApp(
        tester,
        updateService: UpdateService(isAndroid: false),
        surfaceSize: const Size(390, 844),
      );
      await tester.tap(find.bySemanticsIdentifier('drawer.more'));
      await tester.pumpAndSettle();

      expect(find.text('Eletroluk WorkShop'), findsOneWidget);
      expect(find.text('Gestão de Oficina'), findsOneWidget);
      expect(find.text('Configurações'), findsOneWidget);
      expect(find.text('Atualizações'), findsOneWidget);
      expect(find.text('Sair'), findsOneWidget);
      expect(find.text('Logout'), findsNothing);
      expect(find.text('Abrir pasta de logs'), findsNothing);

      await tester.tap(find.bySemanticsIdentifier('more.settings'));
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Configurações'), findsWidgets);
      expect(find.bySemanticsIdentifier('drawer.home'), findsNothing);
    });

    testWidgets('"Sair" faz logout e navega para a Configuração Inicial', (
      tester,
    ) async {
      final auth = FakeAuthService();
      await _pumpRootApp(
        tester,
        updateService: UpdateService(isAndroid: false),
        surfaceSize: const Size(390, 844),
        authService: auth,
      );
      await tester.tap(find.bySemanticsIdentifier('drawer.more'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsIdentifier('more.logout'));
      await tester.pumpAndSettle();

      expect(auth.logoutCalls, 1);
      expect(find.text('Setup'), findsOneWidget);
    });

    for (final size in const [Size(390, 844), Size(360, 740)]) {
      testWidgets(
        'folha "Mais" sem overflow em ${size.width.toInt()}px com fonte 1.3x',
        (tester) async {
          await _pumpRootApp(
            tester,
            updateService: UpdateService(isAndroid: false),
            surfaceSize: size,
            textScale: 1.3,
          );
          await tester.tap(find.bySemanticsIdentifier('drawer.more'));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Sair'), findsOneWidget);
          expect(find.bySemanticsIdentifier('more.logout'), findsOneWidget);
        },
      );
    }
  });

  group('WsScaffold drawer desktop', () {
    Future<void> pumpDrawer(
      WidgetTester tester, {
      required WsDrawerController controller,
    }) async {
      await pumpAppWidget(
        tester,
        ChangeNotifierProvider<WsDrawerController>.value(
          value: controller,
          child: const WsScaffold(child: Text('conteudo')),
        ),
        surfaceSize: const Size(1280, 900),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('rail 64 recolhido e 224 expandido com marca e sem contagem', (
      tester,
    ) async {
      final controller = WsDrawerController();
      addTearDown(controller.dispose);
      await pumpDrawer(tester, controller: controller);

      final sidebar = find.byKey(const Key('wsScaffold.sidebar'));
      expect(tester.getSize(sidebar).width, 64);
      expect(find.text('Eletroluk WorkShop'), findsNothing);
      expect(find.text('Gestão de Oficina'), findsNothing);

      await tester.tap(find.byTooltip('Expandir menu'));
      await tester.pumpAndSettle();

      expect(tester.getSize(sidebar).width, 224);
      expect(find.text('Eletroluk WorkShop'), findsOneWidget);
      expect(find.text('Gestão de Oficina'), findsOneWidget);
      expect(find.text('Ordens de Serviço'), findsOneWidget);
      expect(
        find.descendant(
          of: sidebar,
          matching: find.textContaining(RegExp(r'\d')),
        ),
        findsNothing,
      );

      await tester.tap(find.byTooltip('Recolher menu'));
      await tester.pumpAndSettle();
      expect(tester.getSize(sidebar).width, 64);
    });

    testWidgets('menu Sistema e Conta mantém itens no desktop', (tester) async {
      await openSystemMenu(
        tester,
        isAndroid: false,
        surfaceSize: const Size(1280, 900),
        textScale: 1.0,
      );

      expect(find.text('Configurações'), findsOneWidget);
      expect(find.text('Atualizações'), findsOneWidget);
      expect(find.text('Logout'), findsOneWidget);
    });
  });

  const sizes = [Size(360, 740), Size(411, 860), Size(1920, 1080)];
  const scales = [1.0, 1.25];

  group('WsScaffold menu Sistema e Conta / folha Mais', () {
    for (final size in sizes) {
      for (final scale in scales) {
        final label = '${size.width.toInt()} px, escala $scale';
        final isMobile = size.width < 800;
        final logoutLabel = isMobile ? 'Sair' : 'Logout';

        testWidgets('mostra Atualizações fora do Android ($label)', (
          tester,
        ) async {
          await openSystemMenu(
            tester,
            isAndroid: false,
            surfaceSize: size,
            textScale: scale,
          );

          expect(find.text(logoutLabel), findsOneWidget);
          expect(find.text('Atualizações'), findsOneWidget);
          if (isMobile) {
            expect(find.text('Configurações'), findsOneWidget);
            expect(find.text('Abrir pasta de logs'), findsNothing);
          }
        });

        testWidgets('esconde Atualizações no Android ($label)', (tester) async {
          await openSystemMenu(
            tester,
            isAndroid: true,
            surfaceSize: size,
            textScale: scale,
          );

          expect(find.text(logoutLabel), findsOneWidget);
          expect(find.text('Atualizações'), findsNothing);
          if (isMobile) {
            expect(find.text('Configurações'), findsOneWidget);
            expect(find.text('Sair'), findsOneWidget);
          }
        });
      }
    }
  });

  group('systemMenuItems', () {
    test('mantém a ordem completa quando há atualizações e logs', () {
      final items = systemMenuItems(showUpdates: true, showLogs: true);

      expect(menuValues(items), ['settings', 'updates', 'logs', 'logout']);
      expect(items.whereType<PopupMenuDivider>(), hasLength(2));
      expect(hasAdjacentDividers(items), isFalse);
    });

    test('sem atualizações nem logs, deixa um único divisor', () {
      final items = systemMenuItems(showUpdates: false, showLogs: false);

      expect(menuValues(items), ['settings', 'logout']);
      expect(items.whereType<PopupMenuDivider>(), hasLength(1));
      expect(hasAdjacentDividers(items), isFalse);
    });

    test('sem atualizações, mantém o grupo de logs entre dois divisores', () {
      final items = systemMenuItems(showUpdates: false, showLogs: true);

      expect(menuValues(items), ['settings', 'logs', 'logout']);
      expect(items.whereType<PopupMenuDivider>(), hasLength(2));
      expect(hasAdjacentDividers(items), isFalse);
    });
  });
}
