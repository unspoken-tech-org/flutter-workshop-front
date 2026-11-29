import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/controllers/customer_register_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/widgets/customer_register_form.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:provider/provider.dart';

class _StubCustomerRepository extends Fake implements CustomerRepository {}

Widget _wrap() => MaterialApp(
  theme: WsTheme.light(),
  home: Scaffold(
    body: SingleChildScrollView(
      child: ChangeNotifierProvider(
        create: (_) => CustomerRegisterController(_StubCustomerRepository()),
        child: const CustomerRegisterForm(),
      ),
    ),
  ),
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

      await tester.tap(find.text('Selecione'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Feminino').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Adicionar telefone secundário'));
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
  });
}
