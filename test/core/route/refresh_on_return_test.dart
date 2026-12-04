import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/app_route.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/core/route/ws_route_observer.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:go_router/go_router.dart';

class _RefreshProbe extends StatefulWidget {
  const _RefreshProbe({required this.onRefresh, this.onOpenPage});

  final Future<void> Function() onRefresh;
  final void Function(BuildContext context)? onOpenPage;

  @override
  State<_RefreshProbe> createState() => _RefreshProbeState();
}

class _RefreshProbeState extends State<_RefreshProbe>
    with RefreshOnReturn<_RefreshProbe> {
  @override
  Future<void> refreshOnReturn() => widget.onRefresh();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('probe'),
          TextButton(
            onPressed: () {
              final onOpenPage = widget.onOpenPage;
              if (onOpenPage != null) {
                onOpenPage(context);
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    body: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('voltar'),
                    ),
                  ),
                ),
              );
            },
            child: const Text('abrir página'),
          ),
          TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('diálogo'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('fechar diálogo'),
                  ),
                ],
              ),
            ),
            child: const Text('abrir diálogo'),
          ),
        ],
      ),
    );
  }
}

void main() {
  testWidgets('recarrega ao voltar de outra rota e ignora fechar diálogos', (
    tester,
  ) async {
    var refreshes = 0;

    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [wsRouteObserver],
        home: _RefreshProbe(
          onRefresh: () async {
            refreshes++;
          },
        ),
      ),
    );

    await tester.tap(find.text('abrir página'));
    await tester.pumpAndSettle();
    expect(refreshes, 0);

    await tester.tap(find.text('voltar'));
    await tester.pumpAndSettle();
    expect(refreshes, 1);

    await tester.tap(find.text('abrir diálogo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('fechar diálogo'));
    await tester.pumpAndSettle();
    expect(refreshes, 1);
  });

  testWidgets('buildRouter registra o observer app-wide no GoRouter', (
    tester,
  ) async {
    var refreshes = 0;
    final authNotifier = AuthNotifier(
      initialState: AuthRouteState.authenticated,
    );
    addTearDown(authNotifier.dispose);

    final router = buildRouter(
      authNotifier,
      routesOverride: [
        GoRoute(
          path: HomePage.route,
          builder: (context, state) => _RefreshProbe(
            onRefresh: () async {
              refreshes++;
            },
            onOpenPage: (context) => context.push('/refresh-probe-next'),
          ),
        ),
        GoRoute(
          path: '/refresh-probe-next',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(),
              child: const Text('voltar rota'),
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    await tester.tap(find.text('abrir página'));
    await tester.pumpAndSettle();
    expect(find.text('voltar rota'), findsOneWidget);

    await tester.tap(find.text('voltar rota'));
    await tester.pumpAndSettle();
    expect(refreshes, 1);
  });
}
