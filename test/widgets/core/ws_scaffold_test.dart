import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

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
}
