import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_notification.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/ready_notification_dialog.dart';

import '../../../../../support/widget_test_harness.dart';

const _rendered =
    'Olá Maria Silva, seu Televisor Samsung UN50 (OS #1001) está pronto para retirada! Valor: R\$ 150,00.';

const _phones = [
  CustomerPhones(id: 1, number: '11999990000', isMain: true),
  CustomerPhones(id: 2, number: '11988887777', isMain: false, name: 'Esposa'),
];

class _Host extends StatelessWidget {
  const _Host({required this.onResult});

  final ValueChanged<StatusChangeNotification?> onResult;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            final result = await ReadyNotificationDialog.show(
              context,
              orderId: 1001,
              renderedMessage: _rendered,
              customerPhones: _phones,
            );
            onResult(result);
          },
          child: const Text('abrir'),
        ),
      ),
    );
  }
}

void main() {
  const prefix = ReadyNotificationDialog.semanticsPrefix;

  Future<List<StatusChangeNotification?>> open(WidgetTester tester) async {
    final results = <StatusChangeNotification?>[];
    await pumpAppWidget(tester, _Host(onResult: results.add));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return results;
  }

  testWidgets('mostra a prévia renderizada e o telefone principal', (
    tester,
  ) async {
    await open(tester);

    expect(find.bySemanticsIdentifier('$prefix.preview'), findsOneWidget);
    expect(find.text(_rendered), findsOneWidget);
    expect(find.textContaining('Telefone principal'), findsOneWidget);
    final checkbox = tester.widget<CheckboxListTile>(
      find.descendant(
        of: find.bySemanticsIdentifier('$prefix.notifyCustomer'),
        matching: find.byType(CheckboxListTile),
      ),
    );
    expect(checkbox.value, isTrue);
  });

  testWidgets('confirmar sem editar envia o template (sem customMessage)', (
    tester,
  ) async {
    final results = await open(tester);

    await tester.tap(find.bySemanticsIdentifier('$prefix.confirm'));
    await tester.pumpAndSettle();

    final result = results.single!;
    expect(result.notifyCustomer, isTrue);
    expect(result.notifyPhoneId, isNull);
    expect(result.customMessage, isNull);
  });

  testWidgets('edição pontual e troca de telefone vão só neste envio', (
    tester,
  ) async {
    final results = await open(tester);

    await tester.tap(find.bySemanticsIdentifier('$prefix.notifyPhone'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('$prefix.notifyPhone.2').last);
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsIdentifier('$prefix.editMessage'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.bySemanticsIdentifier('$prefix.messageInput'),
      'Pode retirar até sexta.',
    );
    await tester.tap(find.bySemanticsIdentifier('$prefix.confirm'));
    await tester.pumpAndSettle();

    final result = results.single!;
    expect(result.notifyCustomer, isTrue);
    expect(result.notifyPhoneId, 2);
    expect(result.customMessage, 'Pode retirar até sexta.');
  });

  testWidgets('desmarcar o envio confirma sem notificação', (tester) async {
    final results = await open(tester);

    await tester.tap(find.bySemanticsIdentifier('$prefix.notifyCustomer'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsIdentifier('$prefix.preview'), findsNothing);

    await tester.tap(find.bySemanticsIdentifier('$prefix.confirm'));
    await tester.pumpAndSettle();

    expect(results.single!.notifyCustomer, isFalse);
  });

  testWidgets('cancelar devolve null', (tester) async {
    final results = await open(tester);

    await tester.tap(find.bySemanticsIdentifier('$prefix.cancel'));
    await tester.pumpAndSettle();

    expect(results, [null]);
  });
}
