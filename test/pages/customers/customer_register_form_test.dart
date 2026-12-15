import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/controllers/customer_register_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/widgets/customer_register_form.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_dropdown_button_form_field.dart';
import 'package:provider/provider.dart';

import '../../support/fakes/fake_customer_repository.dart';

class _StubCustomerRepository extends Fake implements CustomerRepository {}

Widget _wrap({CustomerRepository? repository, TextScaler? textScaler}) =>
    MaterialApp(
      theme: WsTheme.light(),
      builder: textScaler == null
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ChangeNotifierProvider(
            create: (_) => CustomerRegisterController(
              repository ?? _StubCustomerRepository(),
            ),
            child: const CustomerRegisterForm(),
          ),
        ),
      ),
    );

Finder _secondaryField(String id) => find.descendant(
  of: find.bySemanticsIdentifier(id),
  matching: find.byType(EditableText),
);

void main() {
  group('CustomerRegisterForm', () {
    testWidgets('botão Limpar limpa campos, sexo e telefones secundários', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap());

      final clearButton = find.bySemanticsLabel('Limpar');
      expect(clearButton, findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Ex.: Maria da Silva'),
        'Ana',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'cliente@exemplo.com'),
        'ana@x.com',
      );

      await tester.tap(find.bySemanticsIdentifier('customerRegister.gender'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Feminino').last);
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsIdentifier('secondaryPhone.add'));
      await tester.pumpAndSettle();

      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('ana@x.com'), findsOneWidget);
      expect(find.text('Feminino'), findsOneWidget);
      final fieldsWithPhone = find.byType(TextFormField).evaluate().length;

      await tester.tap(clearButton);
      await tester.pumpAndSettle();

      expect(find.text('Ana'), findsNothing);
      expect(find.text('ana@x.com'), findsNothing);
      expect(find.text('Feminino'), findsNothing);
      expect(
        find.byType(TextFormField).evaluate().length,
        lessThan(fieldsWithPhone),
      );
      expect(find.bySemanticsIdentifier('secondaryPhone.0.name'), findsNothing);
    });

    testWidgets(
      'renderiza seções Identificação e Contato com E-mail antes do Telefone principal',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_wrap());

        expect(find.text('Cadastro de Cliente'), findsOneWidget);
        expect(find.text('Identificação'), findsOneWidget);
        expect(find.text('Contato e telefones'), findsOneWidget);

        final emailPos = tester.getTopLeft(find.text('E-mail (opcional)'));
        final phonePos = tester.getTopLeft(find.text('Telefone principal *'));
        expect(emailPos.dx, lessThan(phonePos.dx));
      },
    );

    testWidgets(
      'CNPJ desabilita o campo Sexo e o Limpar restaura o formulário',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_wrap());

        final cpfField = find.widgetWithText(
          TextFormField,
          '000.000.000-00 ou 00.000.000/0000-00',
        );
        expect(cpfField, findsOneWidget);
        expect(find.text('Sexo *'), findsOneWidget);

        await tester.enterText(cpfField, '11.222.333/0001-81');
        await tester.pump();

        expect(find.text('CPF/CNPJ *'), findsOneWidget);
        expect(
          find.text('Sexo'),
          findsOneWidget,
          reason: 'o campo continua visível, sem o asterisco de obrigatório',
        );
        final dropdown = tester.widget<CustomDropdownButtonFormField>(
          find.byType(CustomDropdownButtonFormField),
        );
        expect(dropdown.enabled, isFalse);
        expect(dropdown.hintText, 'Não se aplica a CNPJ');
        final tooltip = tester.widget<Tooltip>(find.byType(Tooltip));
        expect(tooltip.message, contains('não possui sexo'));
        expect(find.text('11.222.333/0001-81'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Limpar'));
        await tester.pumpAndSettle();

        expect(find.text('Sexo *'), findsOneWidget);
        final clearedDropdown = tester.widget<CustomDropdownButtonFormField>(
          find.byType(CustomDropdownButtonFormField),
        );
        expect(clearedDropdown.enabled, isTrue);
        expect(find.text('11.222.333/0001-81'), findsNothing);
        expect(find.byType(Tooltip), findsNothing);
      },
    );

    testWidgets('CPF mantém o campo Sexo habilitado', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap());

      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          '000.000.000-00 ou 00.000.000/0000-00',
        ),
        '529.982.247-25',
      );
      await tester.pump();

      expect(find.text('Sexo *'), findsOneWidget);
      final dropdown = tester.widget<CustomDropdownButtonFormField>(
        find.byType(CustomDropdownButtonFormField),
      );
      expect(dropdown.enabled, isTrue);
      expect(find.byType(Tooltip), findsNothing);
      expect(find.text('529.982.247-25'), findsOneWidget);
    });

    testWidgets('limita a observação a 500 caracteres e mostra o contador', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap());

      final notesEditable = find.descendant(
        of: find.bySemanticsIdentifier('customerRegister.notes'),
        matching: find.byType(EditableText),
      );
      expect(notesEditable, findsOneWidget);
      expect(find.text('0/500'), findsOneWidget);

      await tester.enterText(notesEditable, 'a' * 520);
      await tester.pump();

      expect(
        tester.widget<EditableText>(notesEditable).controller.text.length,
        500,
      );
      expect(find.text('500/500'), findsOneWidget);
    });

    testWidgets('envia a observação do cliente no cadastro', (tester) async {
      tester.view.physicalSize = const Size(1200, 3400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repository = FakeCustomerRepository()
        ..onCreateCustomer = (_) async => const Err(NetworkFailure());
      await tester.pumpWidget(_wrap(repository: repository));

      await _fillRequiredCustomer(tester);
      await tester.enterText(
        find.descendant(
          of: find.bySemanticsIdentifier('customerRegister.notes'),
          matching: find.byType(EditableText),
        ),
        '  Só retira à tarde  ',
      );

      final submit = find.bySemanticsIdentifier('customerRegister.submit');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(repository.createdCustomers, hasLength(1));
      expect(repository.createdCustomers.single.notes, 'Só retira à tarde');
    });

    testWidgets('oferece no máximo 3 telefones secundários', (tester) async {
      tester.view.physicalSize = const Size(1200, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap());

      for (var i = 0; i < 3; i++) {
        await tester.tap(find.bySemanticsIdentifier('secondaryPhone.add'));
        await tester.pumpAndSettle();
      }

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
      expect(find.bySemanticsIdentifier('secondaryPhone.add'), findsNothing);

      await tester.tap(find.bySemanticsIdentifier('secondaryPhone.1.delete'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('secondaryPhone.add'), findsOneWidget);
      expect(find.bySemanticsIdentifier('secondaryPhone.2.name'), findsNothing);
    });

    testWidgets('envia telefone secundário com nome e número', (tester) async {
      tester.view.physicalSize = const Size(1200, 3400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repository = FakeCustomerRepository()
        ..onCreateCustomer = (_) async => const Err(NetworkFailure());
      await tester.pumpWidget(_wrap(repository: repository));
      await _fillRequiredCustomer(tester);

      await tester.tap(find.bySemanticsIdentifier('secondaryPhone.add'));
      await tester.pumpAndSettle();
      await tester.enterText(
        _secondaryField('secondaryPhone.0.name'),
        'Trabalho',
      );
      await tester.enterText(
        _secondaryField('secondaryPhone.0.number'),
        '11988887777',
      );
      await tester.pump();

      final submit = find.bySemanticsIdentifier('customerRegister.submit');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();

      final phones = repository.createdCustomers.single.phones;
      expect(
        phones.any(
          (phone) =>
              !phone.isPrimary &&
              phone.name == 'Trabalho' &&
              phone.number == '11988887777',
        ),
        isTrue,
      );
    });

    testWidgets('telefone secundário incompleto bloqueia o envio', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 3400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repository = FakeCustomerRepository()
        ..onCreateCustomer = (_) async => const Err(NetworkFailure());
      await tester.pumpWidget(_wrap(repository: repository));
      await _fillRequiredCustomer(tester);

      await tester.tap(find.bySemanticsIdentifier('secondaryPhone.add'));
      await tester.pumpAndSettle();
      await tester.enterText(
        _secondaryField('secondaryPhone.0.number'),
        '(11) 9',
      );
      await tester.pump();

      final submit = find.bySemanticsIdentifier('customerRegister.submit');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Telefone incompleto'), findsOneWidget);
      expect(repository.createdCustomers, isEmpty);
    });

    for (final scale in const [1.0, 1.25]) {
      testWidgets('formulário sem overflow em 390px (escala $scale)', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_wrap(textScaler: TextScaler.linear(scale)));
        await tester.pumpAndSettle();

        final addButton = find.bySemanticsIdentifier('secondaryPhone.add');
        await tester.ensureVisible(addButton);
        await tester.pumpAndSettle();
        await tester.tap(addButton);
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsIdentifier('customerRegister.submit'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}

Future<void> _fillRequiredCustomer(WidgetTester tester) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Ex.: Maria da Silva'),
    'Ana',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, '000.000.000-00 ou 00.000.000/0000-00'),
    '529.982.247-25',
  );
  await tester.tap(find.bySemanticsIdentifier('customerRegister.gender'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.bySemanticsIdentifier('customerRegister.gender.Feminino'),
  );
  await tester.pumpAndSettle();
  await tester.enterText(
    find.widgetWithText(TextFormField, '(00) 00000-0000'),
    '11999998888',
  );
}
