import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/exceptions/requisition_exception.dart';
import 'package:flutter_workshop_front/pages/setup/setup_controller.dart';
import 'package:flutter_workshop_front/pages/setup/setup_page.dart';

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
}
