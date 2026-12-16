import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/exceptions/requisition_exception.dart';
import 'package:flutter_workshop_front/pages/setup/setup_controller.dart';
import 'package:flutter_workshop_front/pages/setup/setup_page.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../support/fakes/fake_auth_service.dart';
import '../../support/widget_test_harness.dart';

void main() {
  const fakeApiKey = 'chave-de-api-ficticia';

  group('SetupPage', () {
    testWidgets('mostra erro ao conectar com a chave vazia', (tester) async {
      final authService = FakeAuthService();
      final controller = SetupController(authService: authService);
      await pumpAppWidget(tester, SetupPage(controller: controller));
      await tester.pump();

      await tester.tap(find.bySemanticsIdentifier('setup.submit'));
      await tester.pump();

      expect(find.text('A chave de API não pode estar vazia.'), findsOneWidget);
      expect(controller.errorMessage, 'A chave de API não pode estar vazia.');
      expect(authService.authenticateCalls, 0);
    });

    testWidgets('exibe mensagem genérica de falha ao autenticar', (
      tester,
    ) async {
      final authService = FakeAuthService(
        onAuthenticate: (_) async => throw Exception('401'),
      );
      final controller = SetupController(authService: authService);
      await pumpAppWidget(tester, SetupPage(controller: controller));
      await tester.pump();

      await tester.enterText(
        find.bySemanticsIdentifier('setup.apiKey'),
        fakeApiKey,
      );
      await tester.pump();
      await tester.tap(find.bySemanticsIdentifier('setup.submit'));
      await tester.pumpAndSettle();

      expect(
        find.text('Falha na autenticação. Verifique a chave e sua conexão.'),
        findsOneWidget,
      );
      expect(authService.authenticateCalls, 1);
      expect(authService.lastApiKey, fakeApiKey);
      expect(controller.isLoading, isFalse);
      expect(controller.isSuccess, isFalse);
    });

    testWidgets('preserva a mensagem de erro por tipo devolvida pelo app', (
      tester,
    ) async {
      final authService = FakeAuthService(
        onAuthenticate: (_) async => throw RequisitionException(
          'API Key já vinculada a outro dispositivo.',
          'DEVICE_BOUND',
        ),
      );
      final controller = SetupController(authService: authService);
      await pumpAppWidget(tester, SetupPage(controller: controller));
      await tester.pump();

      await tester.enterText(
        find.bySemanticsIdentifier('setup.apiKey'),
        fakeApiKey,
      );
      await tester.pump();
      await tester.tap(find.bySemanticsIdentifier('setup.submit'));
      await tester.pumpAndSettle();

      expect(
        find.text('API Key já vinculada a outro dispositivo.'),
        findsOneWidget,
      );
    });

    testWidgets('mostra conectando e depois sucesso ao autenticar', (
      tester,
    ) async {
      final completer = Completer<void>();
      final authService = FakeAuthService(
        onAuthenticate: (_) => completer.future,
      );
      final controller = SetupController(authService: authService);
      await pumpAppWidget(tester, SetupPage(controller: controller));
      await tester.pump();

      await tester.enterText(
        find.bySemanticsIdentifier('setup.apiKey'),
        fakeApiKey,
      );
      await tester.pump();
      await tester.tap(find.bySemanticsIdentifier('setup.submit'));
      await tester.pump();

      expect(find.text('Conectando...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(controller.isLoading, isTrue);
      expect(controller.isSuccess, isFalse);
      final connectingButton = tester.widget<FilledButton>(
        find.byType(FilledButton),
      );
      expect(connectingButton.onPressed, isNull);
      final connectingField = tester.widget<TextField>(find.byType(TextField));
      expect(connectingField.enabled, isFalse);

      completer.complete();
      await tester.pumpAndSettle();

      expect(find.text('Conectado'), findsOneWidget);
      expect(
        find.text('Conexão estabelecida com sucesso! Redirecionando...'),
        findsOneWidget,
      );
      expect(controller.isLoading, isFalse);
      expect(controller.isSuccess, isTrue);
      final successButton = tester.widget<FilledButton>(
        find.byType(FilledButton),
      );
      expect(successButton.onPressed, isNull);
    });

    testWidgets('mostra estado de sucesso sem estourar em 1280 e 390', (
      tester,
    ) async {
      for (final size in const [Size(1280, 900), Size(390, 844)]) {
        final authService = FakeAuthService();
        final controller = SetupController(authService: authService);
        await pumpAppWidget(
          tester,
          SetupPage(controller: controller),
          surfaceSize: size,
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.text('Configuração Inicial'), findsOneWidget);
        expect(find.text('Eletroluk WorkShop'), findsOneWidget);
        expect(find.text('Gestão de Oficina'), findsOneWidget);
        expect(find.text('Onde encontro a minha chave?'), findsNothing);

        await tester.enterText(
          find.bySemanticsIdentifier('setup.apiKey'),
          fakeApiKey,
        );
        await tester.pump();
        await tester.tap(find.bySemanticsIdentifier('setup.submit'));
        await tester.pumpAndSettle();

        expect(find.text('Conectado'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('exibe erro longo sem estourar em 1280 e 390', (tester) async {
      for (final size in const [Size(1280, 900), Size(390, 844)]) {
        final authService = FakeAuthService(
          onAuthenticate: (_) async => throw Exception('401'),
        );
        final controller = SetupController(authService: authService);
        await pumpAppWidget(
          tester,
          SetupPage(controller: controller),
          surfaceSize: size,
        );
        await tester.pump();

        await tester.enterText(
          find.bySemanticsIdentifier('setup.apiKey'),
          fakeApiKey,
        );
        await tester.pump();
        await tester.tap(find.bySemanticsIdentifier('setup.submit'));
        await tester.pumpAndSettle();

        expect(
          find.text('Falha na autenticação. Verifique a chave e sua conexão.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('SetupPage mobile 390px (WORKS-146)', () {
    Future<SetupController> pumpMobileSetup(
      WidgetTester tester, {
      FakeAuthService? authService,
      TextScaler textScaler = const TextScaler.linear(1),
      double keyboardInset = 0,
    }) async {
      final service = authService ?? FakeAuthService();
      final controller = SetupController(authService: service);
      addTearDown(controller.dispose);
      if (keyboardInset > 0) {
        tester.view.viewInsets = FakeViewPadding(bottom: keyboardInset);
      }
      addTearDown(tester.view.resetViewInsets);
      await pumpAppWidget(
        tester,
        SetupPage(key: UniqueKey(), controller: controller),
        surfaceSize: const Size(390, 844),
        textScaler: textScaler,
      );
      await tester.pump();
      return controller;
    }

    testWidgets('mostra marca, card, campo mascarado e botão 48px em 390x844', (
      tester,
    ) async {
      await pumpMobileSetup(tester);

      expect(find.text('Eletroluk WorkShop'), findsOneWidget);
      expect(find.text('Gestão de Oficina'), findsOneWidget);
      expect(find.text('Configuração Inicial'), findsOneWidget);
      expect(
        find.text(
          'Para começar a utilizar o sistema, insira a chave de acesso fornecida pelo seu administrador.',
        ),
        findsOneWidget,
      );
      expect(find.text('Chave de API'), findsOneWidget);
      expect(find.text('Insira a sua Chave de API'), findsOneWidget);
      expect(find.byIcon(Symbols.vpn_key), findsOneWidget);
      expect(find.text('Conectar ao Servidor'), findsOneWidget);
      expect(
        find.text('© Eletroluk WorkShop. Todos os direitos reservados.'),
        findsOneWidget,
      );
      expect(find.text('Onde encontro a minha chave?'), findsNothing);

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.obscureText, isTrue);
      expect(find.bySemanticsIdentifier('setup.apiKey'), findsOneWidget);
      final fieldRect = tester.getRect(
        find.bySemanticsIdentifier('setup.apiKey'),
      );
      expect(fieldRect.width, greaterThan(300));
      expect(fieldRect.height, greaterThanOrEqualTo(44));
      final buttonRect = tester.getRect(
        find.bySemanticsIdentifier('setup.submit'),
      );
      expect(buttonRect.width, greaterThan(300));
      expect(buttonRect.height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    });

    testWidgets('estados vazio, falha, conectando e sucesso em mobile', (
      tester,
    ) async {
      final emptyController = await pumpMobileSetup(tester);
      await tester.tap(find.bySemanticsIdentifier('setup.submit'));
      await tester.pump();
      expect(find.text('A chave de API não pode estar vazia.'), findsOneWidget);
      expect(
        emptyController.errorMessage,
        'A chave de API não pode estar vazia.',
      );
      expect(tester.takeException(), isNull);

      final failingController = await pumpMobileSetup(
        tester,
        authService: FakeAuthService(
          onAuthenticate: (_) async => throw Exception('401'),
        ),
      );
      await tester.enterText(
        find.bySemanticsIdentifier('setup.apiKey'),
        fakeApiKey,
      );
      await tester.pump();
      await tester.tap(find.bySemanticsIdentifier('setup.submit'));
      await tester.pumpAndSettle();
      expect(
        find.text('Falha na autenticação. Verifique a chave e sua conexão.'),
        findsOneWidget,
      );
      expect(failingController.isLoading, isFalse);
      expect(tester.takeException(), isNull);

      final completer = Completer<void>();
      final connectingController = await pumpMobileSetup(
        tester,
        authService: FakeAuthService(onAuthenticate: (_) => completer.future),
      );
      await tester.enterText(
        find.bySemanticsIdentifier('setup.apiKey'),
        fakeApiKey,
      );
      await tester.pump();
      await tester.tap(find.bySemanticsIdentifier('setup.submit'));
      await tester.pump();
      expect(find.text('Conectando...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(connectingController.isLoading, isTrue);
      final connectingField = tester.widget<TextField>(find.byType(TextField));
      expect(connectingField.enabled, isFalse);
      expect(tester.takeException(), isNull);

      completer.complete();
      await tester.pumpAndSettle();
      expect(find.text('Conectado'), findsOneWidget);
      expect(
        find.text('Conexão estabelecida com sucesso! Redirecionando...'),
        findsOneWidget,
      );
      expect(connectingController.isSuccess, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'teclado viewInsets 300 e fonte 1.3x mantém campo e botão visíveis',
      (tester) async {
        await pumpMobileSetup(
          tester,
          textScaler: const TextScaler.linear(1.3),
          keyboardInset: 300,
        );

        final fieldFinder = find.bySemanticsIdentifier('setup.apiKey');
        await tester.tap(fieldFinder);
        await tester.pump();
        final fieldRect = tester.getRect(fieldFinder);
        final buttonRect = tester.getRect(
          find.bySemanticsIdentifier('setup.submit'),
        );
        const visibleBottom = 844 - 300;
        expect(fieldRect.top, greaterThanOrEqualTo(0));
        expect(fieldRect.bottom, lessThanOrEqualTo(visibleBottom));
        expect(buttonRect.top, greaterThanOrEqualTo(fieldRect.bottom));
        expect(buttonRect.bottom, lessThanOrEqualTo(visibleBottom));
        expect(tester.takeException(), isNull);

        await tester.tap(find.bySemanticsIdentifier('setup.submit'));
        await tester.pump();
        expect(
          find.text('A chave de API não pode estar vazia.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
