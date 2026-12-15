// Customer scenarios against the local E2E API (skill e2e-local-api).
// Run with .agents/skills/flutter-ui-mcp/scripts/run_integration_tests.sh.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/widgets/customer_list_card.dart';
import 'package:integration_test/integration_test.dart';

import 'support/harness.dart';

/// The card shows the name with capitalised words.
Finder _card(String name) => find.ancestor(
  of: find.textContaining(RegExp('^$name\$', caseSensitive: false)),
  matching: find.byType(CustomerListCard),
);

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton).hitTestable());
  await tester.pump();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'customer list reloads after register and after editing, keeping search',
    (tester) async {
      await bootApp(tester, (tester) async {
        final tag = uniqueTag();
        final name = 'Cliente Teste $tag';
        final search = field(identifier: 'customers.search');

        await tapId(tester, 'drawer.customers');
        await enter(tester, search, tag);
        await pumpUntilFound(tester, find.text('Nenhum cliente encontrado'));

        // Register: the page replaces itself by the detail (pushReplacement).
        await tapId(tester, 'customers.add');
        await enter(tester, field(identifier: 'customerRegister.name'), name);
        await enter(
          tester,
          field(identifier: 'customerRegister.cpf'),
          randomCpf(),
        );
        await enter(
          tester,
          field(identifier: 'customerRegister.mainPhone'),
          randomPhone(),
        );
        await tapId(tester, 'customerRegister.gender');
        await tapId(tester, 'customerRegister.gender.Masculino');
        await tapId(tester, 'customerRegister.submit');
        await pumpUntilFound(tester, byId('customerDetail.edit'));

        await _back(tester);
        await pumpUntilFound(tester, _card(name));
        expect(fieldText(tester, search), tag);

        // Edit in the detail, then back to the list.
        await tester.tap(_card(name));
        await tapId(tester, 'customerDetail.edit');
        await enter(tester, field(label: 'Nome'), '$name Editado');
        await tapId(tester, 'customerDetail.save');
        await pumpUntilFound(tester, byId('customerDetail.edit'));

        await _back(tester);
        await pumpUntilFound(tester, _card('$name Editado'));
        expect(fieldText(tester, search), tag);
      });
    },
  );

  testWidgets('registers a CNPJ customer without gender and finds it by CNPJ', (
    tester,
  ) async {
    await bootApp(tester, (tester) async {
      final tag = uniqueTag();
      final name = 'Empresa Teste $tag';
      final cnpj = randomCnpj();
      final formatted = BrFormat.document(cnpj);
      final search = field(identifier: 'customers.search');

      await tapId(tester, 'drawer.customers');
      await enter(tester, search, tag);
      await pumpUntilFound(tester, find.text('Nenhum cliente encontrado'));

      await tapId(tester, 'customers.add');
      await enter(tester, field(identifier: 'customerRegister.name'), name);
      await enter(tester, field(identifier: 'customerRegister.cpf'), cnpj);
      // CNPJ is a company: the gender field is not offered nor sent.
      await pumpUntilGone(tester, byId('customerRegister.gender'));
      await enter(
        tester,
        field(identifier: 'customerRegister.mainPhone'),
        randomPhone(),
      );
      await tapId(tester, 'customerRegister.submit');
      await pumpUntilFound(tester, byId('customerDetail.edit'));

      // The sheet shows the masked CNPJ and no gender.
      expect(
        fieldText(tester, field(identifier: 'customerDetail.cpf')),
        formatted,
      );
      expect(byId('customerDetail.gender'), findsNothing);

      await _back(tester);
      await pumpUntilFound(tester, _card(name));

      // Search by the masked CNPJ reaches the same customer.
      await enter(tester, search, formatted);
      await pumpUntilFound(tester, _card(name));
      expect(fieldText(tester, search), formatted);
    });
  });

  testWidgets('invalid name and e-mail block saving the customer', (
    tester,
  ) async {
    await bootApp(tester, (tester) async {
      await tapId(tester, 'drawer.customers');
      await tapId(tester, 'customersList.card.1');
      await tapId(tester, 'customerDetail.edit');
      final name = field(label: 'Nome');
      await pumpUntilFound(tester, name);
      final original = fieldText(tester, name);

      final putsBefore = proxyRequests('PUT /v1/customer');

      await enter(tester, name, '   ');
      await enter(tester, field(label: 'Email'), 'sem-dominio@');
      await tapId(tester, 'customerDetail.save');
      await pumpUntilFound(tester, find.text('Por favor, insira um nome'));
      expect(find.text('O email é inválido'), findsOneWidget);
      // Still editing, and nothing reached the API.
      expect(byId('customerDetail.save'), findsOneWidget);
      await settleFor(tester, const Duration(milliseconds: 500));
      expect(proxyRequests('PUT /v1/customer'), putsBefore);

      await tapId(tester, 'customerDetail.cancel');
      await pumpUntilFound(tester, byId('customerDetail.edit'));
      expect(fieldText(tester, field(label: 'Nome')), original);
    });
  });
}
