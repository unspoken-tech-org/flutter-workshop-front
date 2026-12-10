import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/widgets/customer_step_section.dart';

import '../../../../support/widget_test_harness.dart';

void main() {
  testWidgets(
    'o identifier do card acompanha o cliente quando os resultados mudam',
    (tester) async {
      configureDesktopTestViewport(tester);
      final hostKey = GlobalKey<_CustomerStepHostState>();

      await tester.pumpWidget(_CustomerStepHost(key: hostKey));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.customerCard.8'),
        findsOneWidget,
      );
      expect(find.text('Cliente Oito'), findsOneWidget);
      final previousCard = tester.element(
        find.bySemanticsIdentifier('newOrder.customerCard.8'),
      );

      hostKey.currentState!.replaceMatches([_match(9, 'Cliente Nove')]);
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('newOrder.customerCard.9'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('newOrder.customerCard.8'),
        findsNothing,
      );
      expect(find.text('Cliente Nove'), findsOneWidget);
      expect(find.text('Cliente Oito'), findsNothing);
      expect(
        identical(
          previousCard,
          tester.element(find.bySemanticsIdentifier('newOrder.customerCard.9')),
        ),
        isFalse,
        reason:
            'o card precisa ser recriado para o nó de semântica não reutilizar '
            'o identifier do cliente anterior',
      );
    },
  );

  testWidgets('mostra a observação do cliente no card do passo 1 (D-14)', (
    tester,
  ) async {
    configureDesktopTestViewport(tester);

    await tester.pumpWidget(
      _CustomerStepHost(
        initialMatches: [_match(8, 'Cliente Oito', notes: 'Só retira à tarde')],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Obs.: Só retira à tarde'), findsOneWidget);
  });

  testWidgets('não mostra observação quando o cliente não tem uma', (
    tester,
  ) async {
    configureDesktopTestViewport(tester);

    await tester.pumpWidget(
      _CustomerStepHost(initialMatches: [_match(8, 'Cliente Oito')]),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Obs.:'), findsNothing);
  });

  group('busca de cliente', () {
    Future<List<String>> type(WidgetTester tester, String text) async {
      final queries = <String>[];
      configureDesktopTestViewport(tester);
      await tester.pumpWidget(_CustomerStepHost(onQueryChanged: queries.add));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.bySemanticsIdentifier('newOrder.customerSearch'),
          matching: find.byType(EditableText),
        ),
        text,
      );
      await tester.pump(const Duration(milliseconds: 200));
      return queries;
    }

    testWidgets('mostra o selo da OS e envia o texto como digitado', (
      tester,
    ) async {
      final queries = await type(tester, 'os 12');

      expect(find.text('OS-0012'), findsOneWidget);
      expect(queries, ['os 12']);
    });

    testWidgets('mostra o selo do aparelho e envia o texto como digitado', (
      tester,
    ) async {
      final queries = await type(tester, 'AP-12');

      expect(find.text('AP-0012'), findsOneWidget);
      expect(queries, ['AP-12']);
    });

    testWidgets('telefone não ganha selo de OS e segue para a busca', (
      tester,
    ) async {
      final queries = await type(tester, '11987654321');

      expect(find.text('OS-11987654321'), findsNothing);
      expect(queries, ['11987654321']);
    });
  });

  testWidgets('cadastro rápido limita a observação a 500 caracteres', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 2400));

    await tester.pumpWidget(const _QuickRegisterHost());
    await tester.pumpAndSettle();

    final notesField = find.descendant(
      of: find.bySemanticsIdentifier('newOrder.quickCustomerNotes'),
      matching: find.byType(EditableText),
    );
    expect(notesField, findsOneWidget);

    await tester.enterText(notesField, 'a' * 520);
    await tester.pump();

    final field = tester.widget<TextFormField>(
      find.descendant(
        of: find.bySemanticsIdentifier('newOrder.quickCustomerNotes'),
        matching: find.byType(TextFormField),
      ),
    );
    expect(field.controller!.text.length, 500);
    expect(find.text('500/500'), findsOneWidget);
  });

  group('cadastro rápido exige CPF/CNPJ e sexo (bug do passo 1)', () {
    Future<List<NewOrderCustomer>> pumpHost(WidgetTester tester) async {
      configureDesktopTestViewport(tester, size: const Size(1200, 2400));
      final created = <NewOrderCustomer>[];
      await tester.pumpWidget(_QuickRegisterHost(onCreate: created.add));
      await tester.pumpAndSettle();
      return created;
    }

    Future<void> fillBaseFields(WidgetTester tester, {String? document}) async {
      await tester.enterText(
        find.descendant(
          of: find.bySemanticsIdentifier('newOrder.quickCustomerName'),
          matching: find.byType(EditableText),
        ),
        'Maria Silva',
      );
      await tester.enterText(
        find.descendant(
          of: find.bySemanticsIdentifier('newOrder.quickCustomerPhone'),
          matching: find.byType(EditableText),
        ),
        '(11) 99999-0000',
      );
      if (document != null) {
        await tester.enterText(
          find.descendant(
            of: find.bySemanticsIdentifier('newOrder.quickCustomerDoc'),
            matching: find.byType(EditableText),
          ),
          document,
        );
      }
      await tester.pumpAndSettle();
    }

    Future<void> chooseGender(WidgetTester tester, String gender) async {
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.quickCustomerGender'),
      );
      await tester.pumpAndSettle();
      // O nó de semântica da opção não é hit-testable: o toque é recebido pelo
      // InkWell do item, logo acima (mesmo caso de `contact_form_dialog_test`).
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.quickCustomerGender.$gender'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
    }

    Future<void> submit(WidgetTester tester) async {
      final button = find.bySemanticsIdentifier('newOrder.quickCustomerSubmit');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    testWidgets('não cria cliente sem documento', (tester) async {
      final created = await pumpHost(tester);
      await fillBaseFields(tester);
      await chooseGender(tester, 'Feminino');

      await submit(tester);

      expect(find.text(FormValidators.requiredCpfCnpj), findsOneWidget);
      expect(created, isEmpty);
    });

    testWidgets('não cria cliente CPF sem sexo', (tester) async {
      final created = await pumpHost(tester);
      await fillBaseFields(tester, document: '529.982.247-25');

      await submit(tester);

      expect(find.text('Por favor, selecione o sexo'), findsOneWidget);
      expect(created, isEmpty);
    });

    testWidgets('cria cliente CPF com o sexo escolhido', (tester) async {
      final created = await pumpHost(tester);
      await fillBaseFields(tester, document: '529.982.247-25');
      await chooseGender(tester, 'Feminino');

      await submit(tester);

      expect(created, hasLength(1));
      expect(created.single.document, '529.982.247-25');
      expect(created.single.gender, 'Feminino');
    });

    testWidgets('CNPJ bloqueia o sexo e não envia o valor', (tester) async {
      final created = await pumpHost(tester);
      await fillBaseFields(tester, document: '11.222.333/0001-81');

      expect(find.text('Não se aplica a CNPJ'), findsOneWidget);
      expect(find.text('Sexo *'), findsNothing);

      await submit(tester);

      expect(created, hasLength(1));
      expect(created.single.document, '11.222.333/0001-81');
      expect(created.single.gender, isNull);
    });

    testWidgets(
      'telefone secundário no Form aninhado: incompleto bloqueia; completo segue com nome e número',
      (tester) async {
        final created = await pumpHost(tester);
        await fillBaseFields(tester, document: '529.982.247-25');
        await chooseGender(tester, 'Feminino');
        await tester.tap(find.bySemanticsIdentifier('secondaryPhone.add'));
        await tester.pumpAndSettle();

        Finder secondaryField(String id) => find.descendant(
          of: find.bySemanticsIdentifier(id),
          matching: find.byType(EditableText),
        );
        await tester.enterText(
          secondaryField('secondaryPhone.0.name'),
          'Esposa',
        );
        await tester.enterText(
          secondaryField('secondaryPhone.0.number'),
          '(11) 9',
        );
        await tester.pumpAndSettle();

        await submit(tester);

        expect(find.text(FormValidators.incompletePhone), findsOneWidget);
        expect(created, isEmpty);

        await tester.enterText(
          secondaryField('secondaryPhone.0.number'),
          '(11) 98888-7777',
        );
        await tester.pumpAndSettle();

        await submit(tester);

        expect(created, hasLength(1));
        expect(created.single.secondaryPhones.single.name, 'Esposa');
        expect(created.single.secondaryPhones.single.number, '(11) 98888-7777');
      },
    );
  });
}

NewOrderLookupMatch _match(int id, String name, {String? notes}) {
  return NewOrderLookupMatch(
    customer: NewOrderCustomer(
      id: id,
      name: name,
      phone: '(11) 90000-0000',
      notes: notes,
    ),
  );
}

class _QuickRegisterHost extends StatelessWidget {
  const _QuickRegisterHost({this.onCreate});

  final ValueChanged<NewOrderCustomer>? onCreate;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CustomerStepSection(
            matches: const [],
            onQueryChanged: (_) {},
            selectedCustomer: null,
            isQuickRegister: true,
            onSelectCustomer: (customer, {matchedDevice}) {},
            onToggleQuickRegister: (_) {},
            onCreateQuickCustomer: onCreate ?? (_) {},
          ),
        ),
      ),
    );
  }
}

class _CustomerStepHost extends StatefulWidget {
  const _CustomerStepHost({
    super.key,
    this.initialMatches,
    this.onQueryChanged,
  });

  final List<NewOrderLookupMatch>? initialMatches;
  final ValueChanged<String>? onQueryChanged;

  @override
  State<_CustomerStepHost> createState() => _CustomerStepHostState();
}

class _CustomerStepHostState extends State<_CustomerStepHost> {
  late List<NewOrderLookupMatch> _matches =
      widget.initialMatches ?? [_match(8, 'Cliente Oito')];
  NewOrderCustomer? _selectedCustomer;

  void replaceMatches(List<NewOrderLookupMatch> matches) {
    setState(() => _matches = matches);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: CustomerStepSection(
          matches: _matches,
          onQueryChanged: widget.onQueryChanged ?? (_) {},
          selectedCustomer: _selectedCustomer,
          isQuickRegister: false,
          onSelectCustomer: (customer, {matchedDevice}) {
            setState(() => _selectedCustomer = customer);
          },
          onToggleQuickRegister: (_) {},
          onCreateQuickCustomer: (_) {},
        ),
      ),
    );
  }
}
