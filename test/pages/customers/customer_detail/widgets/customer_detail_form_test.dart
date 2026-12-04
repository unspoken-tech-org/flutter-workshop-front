import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/controllers/customer_detail_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_detail_form.dart';
import 'package:flutter_workshop_front/widgets/shared/secondary_phones_widget.dart';
import 'package:provider/provider.dart';

import '../../../../support/fakes/fake_customer_repository.dart';
import '../../../../support/fixtures/customer_fixture.dart';
import '../../../../support/widget_test_harness.dart';

/// Telefones com o mesmo conteúdo, mas instâncias novas: é o que uma recarga
/// do servidor devolve e o que mudava o `hashCode` da lista.
CustomerModel _customer() => makeCustomerModel(
  phones: [
    PhoneModel(idCellphone: 1, number: '11999999999', main: true),
    PhoneModel(
      idCellphone: 2,
      number: '1133334444',
      name: 'Trabalho',
      main: false,
    ),
  ],
);

Widget _host(CustomerDetailController controller, CustomerModel customer) {
  return MaterialApp(
    home: Scaffold(
      body: ChangeNotifierProvider.value(
        value: controller,
        child: SingleChildScrollView(
          child: CustomerDetailForm(customer: customer, controller: controller),
        ),
      ),
    ),
  );
}

String _textOf(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .controller
    .text;

void main() {
  testWidgets(
    'recarga do cliente com os mesmos telefones preserva o texto digitado',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1080));
      final controller = CustomerDetailController(FakeCustomerRepository())
        ..setEditing(true);

      await tester.pumpWidget(_host(controller, _customer()));
      await tester.pump();

      final numberField = find
          .descendant(
            of: find.byType(SecondaryPhonesWidget),
            matching: find.byType(TextFormField),
          )
          .at(1);
      await tester.enterText(numberField, '11988887777');
      final typed = _textOf(tester, numberField);
      expect(typed, isNot('1133334444'));

      final stateBefore = tester.state<State<SecondaryPhonesWidget>>(
        find.byType(SecondaryPhonesWidget),
      );

      // Volta de outra rota: o formulário é reconstruído com o cliente relido,
      // de mesmo conteúdo.
      await tester.pumpWidget(_host(controller, _customer()));
      await tester.pump();

      final stateAfter = tester.state<State<SecondaryPhonesWidget>>(
        find.byType(SecondaryPhonesWidget),
      );
      expect(identical(stateBefore, stateAfter), isTrue);
      expect(_textOf(tester, numberField), typed);
    },
  );
}
