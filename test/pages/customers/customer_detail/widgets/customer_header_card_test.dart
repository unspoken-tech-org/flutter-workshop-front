import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_header_card.dart';

import '../../../../support/fixtures/customer_fixture.dart';

Widget _wrap(CustomerModel customer) => MaterialApp(
  theme: WsTheme.light(),
  home: Scaffold(
    body: SingleChildScrollView(
      child: CustomerHeaderCard(
        customer: customer,
        physicalDeviceCount: 0,
        totalOrdersCount: 0,
        onSaveCustomer: (_) async => true,
      ),
    ),
  ),
);

void main() {
  group('CustomerHeaderCard', () {
    testWidgets('rotula CPF e oferece copiar o documento', (tester) async {
      await tester.pumpWidget(_wrap(makeCustomerModel()));

      expect(find.text('CPF'), findsOneWidget);
      expect(find.text('CPF/CNPJ'), findsNothing);
      expect(find.bySemanticsLabel('Copiar CPF'), findsOneWidget);
    });

    testWidgets('rotula CNPJ quando o documento é pessoa jurídica', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(makeCustomerModel(cpf: '11222333000181')));

      expect(find.text('CNPJ'), findsOneWidget);
      expect(find.text('11.222.333/0001-81'), findsOneWidget);
      expect(find.bySemanticsLabel('Copiar CNPJ'), findsOneWidget);
    });

    testWidgets('copia o documento formatado para a área de transferência', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.pumpWidget(_wrap(makeCustomerModel()));
      await tester.tap(find.bySemanticsLabel('Copiar CPF'));
      await tester.pump();

      final copy = calls.firstWhere(
        (call) => call.method == 'Clipboard.setData',
      );
      expect(
        (copy.arguments as Map<Object?, Object?>)['text'],
        '529.982.247-25',
      );
    });

    testWidgets('oferece copiar o telefone principal e os secundários', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          makeCustomerModel(
            phones: [
              PhoneModel(
                idCellphone: 10,
                number: '11999991111',
                main: true,
                name: 'Celular',
              ),
              PhoneModel(
                idCellphone: 11,
                number: '1133334444',
                main: false,
                name: 'Recado',
              ),
            ],
          ),
        ),
      );

      expect(find.text('(11) 99999-1111'), findsOneWidget);
      expect(find.text('(11) 3333-4444'), findsOneWidget);
      expect(find.bySemanticsLabel('Copiar Celular'), findsOneWidget);
      expect(find.bySemanticsLabel('Copiar Recado'), findsOneWidget);
    });

    testWidgets('edição mantém o rótulo CPF/CNPJ', (tester) async {
      await tester.pumpWidget(_wrap(makeCustomerModel()));

      await tester.tap(find.bySemanticsLabel('Editar cliente'));
      await tester.pumpAndSettle();

      expect(find.text('CPF/CNPJ *'), findsOneWidget);
      expect(find.text('CPF'), findsNothing);
    });
  });
}
