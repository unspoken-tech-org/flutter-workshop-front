import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/customer_register_page.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_dropdown_button_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';
import 'package:provider/provider.dart';

import '../../../support/fakes/fake_customer_repository.dart';

Future<FakeCustomerRepository> _pumpRegisterPage(
  WidgetTester tester, {
  FakeCustomerRepository? repository,
  TextScaler textScaler = const TextScaler.linear(1.3),
  double keyboardInset = 0,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboardInset);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.view.resetViewInsets();
  });

  final repo =
      repository ??
      (FakeCustomerRepository()
        ..createCustomerResult = const Err(NetworkFailure()));

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<CustomerRepository>.value(value: repo),
        ChangeNotifierProvider(create: (_) => WsDrawerController()),
      ],
      child: MaterialApp(
        theme: WsTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
        home: const CustomerRegisterPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

Finder _editable(String semanticsId) => find.descendant(
  of: find.bySemanticsIdentifier(semanticsId),
  matching: find.byType(EditableText),
);

void main() {
  group('CustomerRegisterPage mobile 390px', () {
    testWidgets('campo de texto sobe ao topo com o teclado aberto', (
      tester,
    ) async {
      await _pumpRegisterPage(tester, textScaler: const TextScaler.linear(1));
      final field = find.bySemanticsIdentifier('customerRegister.mainPhone');
      final top = tester.getTopLeft(find.byType(KeyboardRevealScrollView)).dy;

      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.tap(field);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(field).dy - top, inInclusiveRange(0, 40));
    });

    testWidgets(
      'mostra 3 cards, campos em 1 coluna e rodapé fixo Limpar/Cadastrar',
      (tester) async {
        await _pumpRegisterPage(tester, textScaler: const TextScaler.linear(1));

        expect(
          find.text(
            'Preencha os dados de identificação e canais de contato do cliente.',
          ),
          findsOneWidget,
        );
        expect(find.text('Identificação'), findsOneWidget);
        expect(find.text('Contato e telefones'), findsOneWidget);
        expect(find.text('Observação'), findsOneWidget);

        final nameRect = tester.getRect(
          find.bySemanticsIdentifier('customerRegister.name'),
        );
        final cpfRect = tester.getRect(
          find.bySemanticsIdentifier('customerRegister.cpf'),
        );
        final genderRect = tester.getRect(
          find.bySemanticsIdentifier('customerRegister.gender'),
        );
        expect(cpfRect.top, greaterThan(nameRect.bottom));
        expect(genderRect.top, greaterThan(cpfRect.bottom));

        final emailRect = tester.getRect(
          find.bySemanticsIdentifier('customerRegister.email'),
        );
        final phoneRect = tester.getRect(
          find.bySemanticsIdentifier('customerRegister.mainPhone'),
        );
        expect(phoneRect.top, greaterThan(emailRect.bottom));

        expect(
          find.bySemanticsIdentifier('customerRegister.clear'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('customerRegister.submit'),
          findsOneWidget,
        );
        expect(find.text('Limpar'), findsOneWidget);
        expect(find.text('Cadastrar cliente'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('CNPJ desabilita Sexo e mostra "Não se aplica a CNPJ" '
        'uma única vez, dentro do campo', (tester) async {
      await _pumpRegisterPage(tester);

      await tester.enterText(
        _editable('customerRegister.cpf'),
        '11.222.333/0001-81',
      );
      await tester.pump();

      expect(find.text('Sexo *'), findsNothing);
      expect(find.text('Sexo'), findsOneWidget);
      final dropdown = tester.widget<CustomDropdownButtonFormField>(
        find.byType(CustomDropdownButtonFormField),
      );
      expect(dropdown.enabled, isFalse);
      expect(dropdown.hintText, 'Não se aplica a CNPJ');
      expect(find.text('Não se aplica a CNPJ'), findsOneWidget);
      expect(
        find.descendant(
          of: find.bySemanticsIdentifier('customerRegister.gender'),
          matching: find.text('Não se aplica a CNPJ'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsIdentifier('customerRegister.clear'));
      await tester.pumpAndSettle();

      expect(find.text('Sexo *'), findsOneWidget);
      expect(find.text('Não se aplica a CNPJ'), findsNothing);
      expect(
        tester
            .widget<CustomDropdownButtonFormField>(
              find.byType(CustomDropdownButtonFormField),
            )
            .enabled,
        isTrue,
      );
    });

    testWidgets('aceita até 3 telefones secundários e limpar restaura tudo', (
      tester,
    ) async {
      await _pumpRegisterPage(tester, textScaler: const TextScaler.linear(1));

      await tester.enterText(_editable('customerRegister.name'), 'Ana');
      await tester.pump();

      for (var i = 0; i < 3; i++) {
        final add = find.bySemanticsIdentifier('secondaryPhone.add');
        await tester.ensureVisible(add);
        await tester.tap(add);
        await tester.pumpAndSettle();
      }
      expect(find.bySemanticsIdentifier('secondaryPhone.add'), findsNothing);
      expect(
        find.bySemanticsIdentifier('secondaryPhone.0.name'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('secondaryPhone.1.number'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('secondaryPhone.2.name'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsIdentifier('secondaryPhone.1.delete'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsIdentifier('secondaryPhone.add'), findsOneWidget);

      await tester.tap(find.bySemanticsIdentifier('customerRegister.clear'));
      await tester.pumpAndSettle();
      expect(find.text('Ana'), findsNothing);
      expect(find.bySemanticsIdentifier('secondaryPhone.0.name'), findsNothing);
    });

    testWidgets(
      'com CNPJ, teclado viewInsets 300 e fonte 1.3x não gera overflow',
      (tester) async {
        await _pumpRegisterPage(
          tester,
          textScaler: const TextScaler.linear(1.3),
          keyboardInset: 300,
        );

        await tester.enterText(
          _editable('customerRegister.cpf'),
          '11.222.333/0001-81',
        );
        await tester.pump();
        expect(find.text('Não se aplica a CNPJ'), findsOneWidget);

        final add = find.bySemanticsIdentifier('secondaryPhone.add');
        await tester.ensureVisible(add);
        await tester.tap(add);
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('secondaryPhone.0.number'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('customerRegister.submit'),
          findsOneWidget,
        );
        final submitRect = tester.getRect(
          find.bySemanticsIdentifier('customerRegister.submit'),
        );
        expect(submitRect.top, greaterThanOrEqualTo(0));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
