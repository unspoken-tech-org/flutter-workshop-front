import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/app_route.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/pages/not_found_page.dart';
import 'package:provider/provider.dart';

import '../support/widget_test_harness.dart';

void main() {
  group('deep links legados de aparelho', () {
    for (final location in const [
      '/device/all',
      '/device/register',
      '/device/123',
    ]) {
      testWidgets('$location cai no NotFoundPage sem lançar', (tester) async {
        configureDesktopTestViewport(tester, size: const Size(1920, 1440));
        final authNotifier = AuthNotifier(
          initialState: AuthRouteState.authenticated,
        );
        final router = buildRouter(authNotifier);
        router.go(location);

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthNotifier>.value(
            value: authNotifier,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(NotFoundPage), findsOneWidget);
        expect(find.text('Página não encontrada'), findsOneWidget);
      });
    }
  });
}
