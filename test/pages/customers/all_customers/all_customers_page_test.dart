import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_search_filter.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/all_customers_page.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/widgets/customer_card_shimmer.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:provider/provider.dart';

import '../../../support/fixtures/customer_fixture.dart';
import '../../../support/fixtures/service_order_fixture.dart';

class _FakeCustomerRepository extends Fake implements CustomerRepository {
  _FakeCustomerRepository({this.customers = const []});

  final List<MinifiedCustomerModel> customers;
  final List<String?> searches = [];
  bool failing = false;

  @override
  Future<Result<Page<MinifiedCustomerModel>>> searchCustomers(
    CustomerSearchFilter? filter,
  ) async {
    final term = filter?.searchName ?? '';
    searches.add(term);
    if (failing) return const Err(NetworkFailure());
    final matches = term.isEmpty
        ? customers
        : customers
              .where(
                (c) =>
                    c.name.toLowerCase().contains(term.toLowerCase()) ||
                    c.cpf.contains(term),
              )
              .toList();
    return Ok(buildPage(matches, totalElements: matches.length));
  }
}

Future<void> _pumpPage(
  WidgetTester tester,
  _FakeCustomerRepository repository, {
  Size surfaceSize = const Size(1440, 1080),
  TextScaler? textScaler,
}) async {
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<CustomerRepository>.value(value: repository),
        ChangeNotifierProvider(create: (_) => WsDrawerController()),
      ],
      child: MaterialApp(
        theme: WsTheme.light(),
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
        home: const AllCustomersPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _searchEditable() => find.descendant(
  of: find.bySemanticsIdentifier('customersList.searchField'),
  matching: find.byType(EditableText),
);

void main() {
  testWidgets('AllCustomersPage renders header, count, and customer cards', (
    tester,
  ) async {
    final repository = _FakeCustomerRepository(
      customers: [
        makeMinifiedCustomer(
          customerId: 10,
          name: 'Maria Silva',
          cpf: '12345678901',
          mainPhone: '11999990000',
          email: null,
        ),
      ],
    );

    await _pumpPage(tester, repository);

    expect(find.text('Clientes'), findsWidgets);
    expect(find.text('1 cliente encontrado'), findsOneWidget);
    expect(find.text('Maria Silva'), findsOneWidget);
  });

  testWidgets('pluraliza a contagem para vários clientes', (tester) async {
    final repository = _FakeCustomerRepository(
      customers: [
        makeMinifiedCustomer(customerId: 1, name: 'Ana Silva'),
        makeMinifiedCustomer(customerId: 2, name: 'Bruno Silva'),
      ],
    );

    await _pumpPage(tester, repository);

    expect(find.text('2 clientes encontrados'), findsOneWidget);
  });

  testWidgets('botão × só aparece com texto e limpa a busca', (tester) async {
    final repository = _FakeCustomerRepository(
      customers: [
        makeMinifiedCustomer(
          customerId: 10,
          name: 'Maria Fernanda Silva',
          cpf: '52998224725',
        ),
      ],
    );

    await _pumpPage(tester, repository);
    expect(
      find.bySemanticsIdentifier('customersList.searchField.clear'),
      findsNothing,
    );

    await tester.enterText(_searchEditable(), 'Maria');
    await tester.pump();
    expect(
      find.bySemanticsIdentifier('customersList.searchField.clear'),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(repository.searches.last, 'Maria');

    await tester.tap(
      find.bySemanticsIdentifier('customersList.searchField.clear'),
    );
    await tester.pumpAndSettle();

    expect(tester.widget<EditableText>(_searchEditable()).controller.text, '');
    expect(
      find.bySemanticsIdentifier('customersList.searchField.clear'),
      findsNothing,
    );
    expect(repository.searches.last, '');
  });

  testWidgets(
    'estado sem resultado mostra textos e "Limpar busca" limpa a busca',
    (tester) async {
      final repository = _FakeCustomerRepository(
        customers: [
          makeMinifiedCustomer(customerId: 10, name: 'Maria Fernanda Silva'),
        ],
      );

      await _pumpPage(tester, repository);

      await tester.enterText(_searchEditable(), 'fulano');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('0 clientes encontrados'), findsOneWidget);
      expect(find.text('Nenhum cliente encontrado.'), findsOneWidget);
      expect(
        find.text('Confira a busca ou cadastre um novo cliente.'),
        findsOneWidget,
      );
      expect(find.text('Limpar busca'), findsOneWidget);

      await tester.tap(find.bySemanticsIdentifier('customersList.emptyClear'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<EditableText>(_searchEditable()).controller.text,
        '',
      );
      expect(find.text('Nenhum cliente encontrado.'), findsNothing);
      expect(find.text('Maria Fernanda Silva'), findsOneWidget);
      expect(repository.searches.last, '');
    },
  );

  testWidgets('falha na primeira carga mostra erro com nova tentativa', (
    tester,
  ) async {
    final repository = _FakeCustomerRepository(
      customers: [makeMinifiedCustomer(customerId: 1, name: 'Ana Silva')],
    )..failing = true;

    await _pumpPage(tester, repository);

    expect(find.text('Verifique a conexão e tente novamente.'), findsOneWidget);
    expect(find.text('Nenhum cliente encontrado.'), findsNothing);
    expect(find.textContaining('clientes encontrados'), findsNothing);

    repository.failing = false;
    await tester.tap(find.bySemanticsIdentifier('customersList.retry'));
    await tester.pumpAndSettle();

    expect(find.text('Ana Silva'), findsOneWidget);
    expect(find.text('1 cliente encontrado'), findsOneWidget);
  });

  testWidgets('mostra shimmer enquanto a primeira página carrega', (
    tester,
  ) async {
    final pending = Completer<Result<Page<MinifiedCustomerModel>>>();
    final repository = _PendingRepository(pending.future);
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CustomerRepository>.value(value: repository),
          ChangeNotifierProvider(create: (_) => WsDrawerController()),
        ],
        child: MaterialApp(
          theme: WsTheme.light(),
          home: const AllCustomersPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CustomerCardShimmer), findsWidgets);
    expect(find.textContaining('encontrados'), findsNothing);

    pending.complete(Ok(buildPage(const [], totalElements: 0)));
    await tester.pumpAndSettle();
    expect(find.textContaining('encontrados'), findsOneWidget);
  });

  for (final scale in const [1.0, 1.25]) {
    testWidgets('lista sem overflow em 390px (escala $scale)', (tester) async {
      final repository = _FakeCustomerRepository(
        customers: [
          makeMinifiedCustomer(
            customerId: 13,
            name: 'Maria Aparecida da Silva Oliveira',
            cpf: '52998224725',
            mainPhone: '11999990000',
            email: 'maria.oliveira@exemplo.com.br',
            devicesCount: 3,
            openOrdersCount: 2,
            lastVisitDate: DateTime(2026, 11, 20),
          ),
        ],
      );

      await _pumpPage(
        tester,
        repository,
        surfaceSize: const Size(390, 844),
        textScaler: TextScaler.linear(scale),
      );

      expect(
        find.bySemanticsIdentifier('customersList.card.13'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  group('mobile 390px', () {
    testWidgets(
      'mostra FAB Adicionar Cliente, busca fixa e cards em 1 coluna',
      (tester) async {
        final repository = _FakeCustomerRepository(
          customers: [
            for (var i = 0; i < 6; i++)
              makeMinifiedCustomer(
                customerId: 10 + i,
                name: 'Cliente $i da Silva',
                cpf: '52998224725',
                mainPhone: '11999990000',
                email: 'cliente$i@exemplo.com',
                devicesCount: i,
                openOrdersCount: i.isOdd ? 1 : 0,
                lastVisitDate: DateTime(2026, 11, 20),
              ),
          ],
        );

        await _pumpPage(tester, repository, surfaceSize: const Size(390, 844));

        expect(
          find.bySemanticsIdentifier('customersList.addCustomer'),
          findsOneWidget,
        );
        expect(find.text('Adicionar Cliente'), findsOneWidget);
        expect(find.text('6 clientes encontrados'), findsOneWidget);
        // Sem cabeçalho desktop (o botão de adicionar vira FAB).
        expect(
          find.text('Busque por nome, CPF/CNPJ, telefone, e-mail ou código'),
          findsNothing,
        );

        final searchField = find.bySemanticsIdentifier(
          'customersList.searchField',
        );
        final textField = tester.widget<TextField>(
          find.descendant(of: searchField, matching: find.byType(TextField)),
        );
        expect(textField.decoration?.hintText, contains('e-mail'));

        final first = tester.getRect(
          find.bySemanticsIdentifier('customersList.card.10'),
        );
        final second = tester.getRect(
          find.bySemanticsIdentifier('customersList.card.11'),
        );
        expect(first.width, greaterThan(300));
        expect(second.top, greaterThanOrEqualTo(first.bottom));
        expect(second.left, first.left);

        final searchTopBefore = tester.getTopLeft(searchField).dy;
        await tester.drag(find.byType(ListView), const Offset(0, -250));
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(searchField).dy, searchTopBefore);
      },
    );

    testWidgets('contagem usa singular e mantém FAB no mobile', (tester) async {
      final repository = _FakeCustomerRepository(
        customers: [makeMinifiedCustomer(customerId: 10, name: 'Maria Silva')],
      );

      await _pumpPage(tester, repository, surfaceSize: const Size(390, 844));

      expect(find.text('1 cliente encontrado'), findsOneWidget);
      expect(find.text('Adicionar Cliente'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('customersList.card.10'),
        findsOneWidget,
      );
    });

    testWidgets('sem overflow em 390px com fonte 1.3x e textos longos', (
      tester,
    ) async {
      final repository = _FakeCustomerRepository(
        customers: [
          makeMinifiedCustomer(
            customerId: 13,
            name: 'Maria Aparecida da Silva Oliveira de Albuquerque',
            cpf: '52998224725',
            mainPhone: '11999990000',
            email: 'maria.aparecida.oliveira.albuquerque@exemplo.com.br',
            devicesCount: 12,
            openOrdersCount: 4,
            lastVisitDate: DateTime(2026, 11, 20),
          ),
        ],
      );

      await _pumpPage(
        tester,
        repository,
        surfaceSize: const Size(390, 844),
        textScaler: const TextScaler.linear(1.3),
      );

      expect(
        find.bySemanticsIdentifier('customersList.addCustomer'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('customersList.card.13'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}

class _PendingRepository extends Fake implements CustomerRepository {
  _PendingRepository(this.future);

  final Future<Result<Page<MinifiedCustomerModel>>> future;

  @override
  Future<Result<Page<MinifiedCustomerModel>>> searchCustomers(
    CustomerSearchFilter? filter,
  ) => future;
}
