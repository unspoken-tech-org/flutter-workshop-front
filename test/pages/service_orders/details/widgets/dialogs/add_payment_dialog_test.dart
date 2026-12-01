import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/models/customer_device/device_customer.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/add_payment_dialog.dart';

import '../../../../../support/fixtures/device_customer_fixture.dart';
import '../../../../../support/widget_test_harness.dart';

class _DialogHost extends StatefulWidget {
  final DeviceCustomer deviceCustomer;
  final List<String> technicians;

  const _DialogHost({
    super.key,
    required this.deviceCustomer,
    required this.technicians,
  });

  @override
  State<_DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<_DialogHost> {
  AddPaymentResult? result;

  Future<void> _open() async {
    final selected = await showDialog<AddPaymentResult>(
      context: context,
      builder: (_) => AddPaymentDialog(
        deviceCustomer: widget.deviceCustomer,
        technicians: widget.technicians,
      ),
    );
    if (selected != null && mounted) {
      setState(() => result = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: _open,
          child: const Text('Abrir pagamento'),
        ),
      ),
    );
  }
}

DeviceCustomer _deviceCustomer({
  StatusEnum status = StatusEnum.ready,
  Money? budgetFee = const Money.fromCents(5000),
  Money? serviceValue = const Money.fromCents(15000),
}) {
  return makeDeviceCustomer(
    deviceStatus: status,
    budgetFee: budgetFee,
    serviceValue: serviceValue,
    entryDate: DateTime(2020),
  );
}

Future<GlobalKey<_DialogHostState>> _openDialog(
  WidgetTester tester, {
  required DeviceCustomer deviceCustomer,
  List<String> technicians = const ['Carlos', 'Ana'],
}) async {
  final hostKey = GlobalKey<_DialogHostState>();
  await pumpAppWidget(
    tester,
    _DialogHost(
      key: hostKey,
      deviceCustomer: deviceCustomer,
      technicians: technicians,
    ),
  );
  await tester.tap(find.text('Abrir pagamento'));
  await tester.pumpAndSettle();
  return hostKey;
}

String _triggerId(String field) => 'orderDetails.paymentDialog.$field';

String _optionId(String field, String key) => '${_triggerId(field)}.$key';

Future<void> _openDropdown(WidgetTester tester, String field) async {
  final trigger = find.bySemanticsIdentifier(_triggerId(field));
  await tester.ensureVisible(trigger);
  await tester.pumpAndSettle();
  await tester.tap(trigger);
  await tester.pumpAndSettle();
}

/// O nó de semântica da opção envolve o conteúdo (texto/ícone), que não é
/// hit-testable: o toque é recebido pelo InkWell do item, logo acima. Por isso
/// o aviso "would not hit test" é esperado e fica silenciado.
Future<void> _selectOption(
  WidgetTester tester,
  String field,
  String key,
) async {
  await _openDropdown(tester, field);
  await tester.tap(
    find.bySemanticsIdentifier(_optionId(field, key)),
    warnIfMissed: false,
  );
  await tester.pumpAndSettle();
}

Future<void> _submit(WidgetTester tester) async {
  final submit = find.bySemanticsIdentifier(
    'orderDetails.paymentDialog.submit',
  );
  await tester.ensureVisible(submit);
  await tester.pumpAndSettle();
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

void main() {
  group('render', () {
    testWidgets('mostra os três dropdowns com os ids de semântica', (
      tester,
    ) async {
      await _openDialog(tester, deviceCustomer: _deviceCustomer());

      expect(
        find.bySemanticsIdentifier(_triggerId('category')),
        findsOneWidget,
      );
      expect(find.bySemanticsIdentifier(_triggerId('type')), findsOneWidget);
      expect(
        find.bySemanticsIdentifier(_triggerId('receivedBy')),
        findsOneWidget,
      );
      expect(find.text('Categoria'), findsOneWidget);
      expect(find.text('Tipo de Pagamento'), findsOneWidget);
      expect(find.text('Recebido por'), findsOneWidget);
    });

    testWidgets('categoria usa o rótulo curto e as chaves estáveis', (
      tester,
    ) async {
      await _openDialog(tester, deviceCustomer: _deviceCustomer());

      await _openDropdown(tester, 'category');

      final budgetFee = find.bySemanticsIdentifier(
        _optionId('category', 'budgetFee'),
      );
      expect(budgetFee, findsOneWidget);
      expect(
        find.descendant(
          of: budgetFee,
          matching: find.text('Taxa de orçamento'),
        ),
        findsOneWidget,
      );

      final service = find.bySemanticsIdentifier(
        _optionId('category', 'service'),
      );
      expect(service, findsOneWidget);
      expect(
        find.descendant(of: service, matching: find.text('Serviço')),
        findsOneWidget,
      );
    });

    testWidgets('tipo mostra o ícone de cada forma de pagamento', (
      tester,
    ) async {
      await _openDialog(tester, deviceCustomer: _deviceCustomer());

      await _openDropdown(tester, 'type');

      final pix = find.bySemanticsIdentifier(_optionId('type', 'pix'));
      expect(pix, findsOneWidget);
      expect(
        find.descendant(of: pix, matching: find.byIcon(Icons.pix)),
        findsOneWidget,
      );

      final credito = find.bySemanticsIdentifier(_optionId('type', 'credito'));
      expect(
        find.descendant(of: credito, matching: find.byIcon(Icons.credit_card)),
        findsOneWidget,
      );
    });

    testWidgets('recebido por lista os técnicos pelo nome', (tester) async {
      await _openDialog(tester, deviceCustomer: _deviceCustomer());

      await _openDropdown(tester, 'receivedBy');

      for (final technician in ['Carlos', 'Ana']) {
        final option = find.bySemanticsIdentifier(
          _optionId('receivedBy', technician),
        );
        expect(option, findsOneWidget);
        expect(
          find.descendant(of: option, matching: find.text(technician)),
          findsOneWidget,
        );
      }
    });
  });

  group('validação', () {
    testWidgets('exige categoria, tipo e recebido por', (tester) async {
      await _openDialog(tester, deviceCustomer: _deviceCustomer());

      await _submit(tester);

      expect(find.text('Selecione uma categoria'), findsOneWidget);
      expect(find.text('Selecione um tipo de pagamento'), findsOneWidget);
      expect(find.text('Selecione quem recebeu o pagamento'), findsOneWidget);
    });

    testWidgets('bloqueia serviço em aparelho com status Novo', (tester) async {
      await _openDialog(
        tester,
        deviceCustomer: _deviceCustomer(status: StatusEnum.newDevice),
      );

      await _selectOption(tester, 'category', 'service');
      await _submit(tester);

      expect(
        find.text(
          'Pagamentos de serviços não são permitidos para aparelho com status Novo',
        ),
        findsOneWidget,
      );
    });

    testWidgets('bloqueia pagamento em aparelho descartado', (tester) async {
      await _openDialog(
        tester,
        deviceCustomer: _deviceCustomer(status: StatusEnum.disposed),
      );

      await _selectOption(tester, 'category', 'service');
      await _submit(tester);

      expect(
        find.text('Pagamentos não são permitidos para aparelho descartado'),
        findsOneWidget,
      );
    });

    testWidgets('exige taxa de orçamento definida', (tester) async {
      await _openDialog(
        tester,
        deviceCustomer: _deviceCustomer(budgetFee: null),
      );

      await _selectOption(tester, 'category', 'budgetFee');
      await _submit(tester);

      expect(find.text('Taxa de orçamento não definida'), findsOneWidget);
    });

    testWidgets('limita a taxa ao valor restante da taxa de orçamento', (
      tester,
    ) async {
      await _openDialog(
        tester,
        deviceCustomer: _deviceCustomer(budgetFee: const Money.fromCents(5000)),
      );

      await _selectOption(tester, 'category', 'budgetFee');
      await tester.enterText(
        find.bySemanticsIdentifier('orderDetails.paymentDialog.value'),
        '60,00',
      );
      await tester.pump();
      await _submit(tester);

      expect(
        find.textContaining('excedem o valor da taxa de orçamento'),
        findsOneWidget,
      );
    });
  });

  group('envio', () {
    testWidgets('devolve categoria, tipo e recebido por escolhidos', (
      tester,
    ) async {
      final hostKey = await _openDialog(
        tester,
        deviceCustomer: _deviceCustomer(),
      );

      await _selectOption(tester, 'category', 'service');
      await _selectOption(tester, 'type', 'pix');
      await _selectOption(tester, 'receivedBy', 'Carlos');
      await tester.enterText(
        find.bySemanticsIdentifier('orderDetails.paymentDialog.value'),
        '100,00',
      );
      await tester.pump();

      await _submit(tester);

      expect(find.byType(AddPaymentDialog), findsNothing);
      final result = hostKey.currentState!.result;
      expect(result, isNotNull);
      expect(result!.category, PaymentCategory.service);
      expect(result.paymentType, PaymentType.pix);
      expect(result.amount, const Money.fromCents(10000));
      expect(result.receivedBy, 'Carlos');
      expect(BrFormat.date(result.paymentDate), BrFormat.date(DateTime.now()));
    });
  });
}
