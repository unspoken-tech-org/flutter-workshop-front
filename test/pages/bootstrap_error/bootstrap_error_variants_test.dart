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

  group('BootstrapErrorPage mobile 390px (WORKS-146)', () {
    Future<AuthNotifier> pumpMobileBootstrapError(
      WidgetTester tester,
      AuthRouteState state, {
      TextScaler textScaler = const TextScaler.linear(1),
      double keyboardInset = 0,
    }) async {
      final authNotifier = AuthNotifier(initialState: state);
      final authService = FakeAuthService(authNotifier: authNotifier);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboardInset);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthNotifier>.value(value: authNotifier),
            Provider<AuthService>.value(value: authService),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
            home: const BootstrapErrorPage(),
          ),
        ),
      );
      await tester.pump();
      return authNotifier;
    }

    testWidgets(
      'duas variantes em 390x844 com fonte 1.3x e teclado sem overflow',
      (tester) async {
        for (final (state, title, description) in [
          (
            AuthRouteState.offline,
            'Sem conexão com o servidor',
            'Não foi possível conectar ao servidor para validar sua sessão. '
                'Verifique sua internet e tente novamente.',
          ),
          (
            AuthRouteState.storageError,
            'Erro ao acessar credenciais',
            'Não foi possível acessar as credenciais salvas neste dispositivo. '
                'Tente novamente ou configure uma nova chave de acesso.',
          ),
        ]) {
          await pumpMobileBootstrapError(
            tester,
            state,
            textScaler: const TextScaler.linear(1.3),
            keyboardInset: 300,
          );
          expect(find.text('Eletroluk WorkShop'), findsOneWidget);
          expect(find.text('Gestão de Oficina'), findsOneWidget);
          expect(find.text(title), findsOneWidget);
          expect(find.text(description), findsOneWidget);
          final retryFinder = find.bySemanticsIdentifier(
            'bootstrapError.retry',
          );
          final setupFinder = find.bySemanticsIdentifier(
            'bootstrapError.setup',
          );
          expect(retryFinder, findsOneWidget);
          expect(setupFinder, findsOneWidget);
          expect(find.text('Tentar novamente'), findsOneWidget);
          expect(find.text('Configurar outra chave'), findsOneWidget);
          final retryRect = tester.getRect(retryFinder);
          final setupRect = tester.getRect(setupFinder);
          expect(retryRect.height, greaterThanOrEqualTo(48));
          expect(setupRect.height, greaterThanOrEqualTo(48));
          expect(retryRect.width, greaterThan(280));
          expect(setupRect.width, greaterThan(280));
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets('ações funcionam em mobile', (tester) async {
      final authNotifier = await pumpMobileBootstrapError(
        tester,
        AuthRouteState.offline,
      );
      await tester.tap(find.bySemanticsIdentifier('bootstrapError.setup'));
      await tester.pump();
      expect(authNotifier.state, AuthRouteState.needsSetup);

      await tester.tap(find.bySemanticsIdentifier('bootstrapError.retry'));
      await tester.pump();
      expect(find.text('Tentar novamente'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
