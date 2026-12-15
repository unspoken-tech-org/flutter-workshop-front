import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/pages/bootstrap_error/bootstrap_error_page.dart';
import 'package:flutter_workshop_front/services/auth/auth_service.dart';
import 'package:provider/provider.dart';

import '../../support/fakes/fake_auth_service.dart';

void main() {
  group('BootstrapErrorPage variantes', () {
    testWidgets('nao gera overflow em 1280 e 390 nas duas variantes', (
      tester,
    ) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      for (final size in const [Size(1280, 900), Size(390, 844)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        for (final (state, title) in [
          (AuthRouteState.offline, 'Sem conexão com o servidor'),
          (AuthRouteState.storageError, 'Erro ao acessar credenciais'),
        ]) {
          final authNotifier = AuthNotifier(initialState: state);
          final authService = FakeAuthService(authNotifier: authNotifier);

          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthNotifier>.value(value: authNotifier),
                Provider<AuthService>.value(value: authService),
              ],
              child: const MaterialApp(home: BootstrapErrorPage()),
            ),
          );
          await tester.pump();

          expect(find.text(title), findsOneWidget);
          expect(find.text('Tentar novamente'), findsOneWidget);
          expect(find.text('Configurar outra chave'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      }
    });
  });
}
