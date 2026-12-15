import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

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

/// Monta o scaffold e abre o menu "Sistema e Conta" (celular: ícone no
/// AppBar; desktop: cartão da sidebar).
Future<void> openSystemMenu(
  WidgetTester tester, {
  required bool isAndroid,
  required Size surfaceSize,
  required double textScale,
}) async {
  final deps = dependenciesWith(UpdateService(isAndroid: isAndroid));
  await pumpAppWidget(
    tester,
    Provider<AppDependencies>.value(
      value: deps,
      child: const WsScaffold(child: Text('conteudo')),
    ),
    surfaceSize: surfaceSize,
    textScaler: TextScaler.linear(textScale),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Sistema e Conta'));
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

  group('WsScaffold menu Sistema e Conta', () {
    for (final size in sizes) {
      for (final scale in scales) {
        final label = '${size.width.toInt()} px, escala $scale';

        testWidgets('mostra Atualizações fora do Android ($label)', (
          tester,
        ) async {
          await openSystemMenu(
            tester,
            isAndroid: false,
            surfaceSize: size,
            textScale: scale,
          );

          expect(find.text('Logout'), findsOneWidget);
          expect(find.text('Atualizações'), findsOneWidget);
        });

        testWidgets('esconde Atualizações no Android ($label)', (tester) async {
          await openSystemMenu(
            tester,
            isAndroid: true,
            surfaceSize: size,
            textScale: scale,
          );

          expect(find.text('Logout'), findsOneWidget);
          expect(find.text('Atualizações'), findsNothing);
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
