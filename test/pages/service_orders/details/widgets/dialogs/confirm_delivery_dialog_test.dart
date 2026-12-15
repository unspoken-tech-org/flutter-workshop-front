import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/confirm_delivery_dialog.dart';

import '../../../../../support/widget_test_harness.dart';

class _DialogHost extends StatefulWidget {
  final int orderId;
  final int? warrantyDays;
  final DateTime? existingDepartureDate;

  const _DialogHost({
    super.key,
    required this.orderId,
    required this.warrantyDays,
    this.existingDepartureDate,
  });

  @override
  State<_DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<_DialogHost> {
  var _opened = false;
  bool? result;

  Future<void> _open() async {
    _opened = true;
    final selected = await ConfirmDeliveryDialog.show(
      context,
      orderId: widget.orderId,
      warrantyDays: widget.warrantyDays,
      existingDepartureDate: widget.existingDepartureDate,
    );
    if (mounted) setState(() => result = selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: _opened ? null : _open,
          child: const Text('Abrir entrega'),
        ),
      ),
    );
  }
}

Future<GlobalKey<_DialogHostState>> _openDialog(
  WidgetTester tester, {
  int orderId = 1001,
  int? warrantyDays = 90,
  DateTime? existingDepartureDate,
}) async {
  final hostKey = GlobalKey<_DialogHostState>();
  await pumpAppWidget(
    tester,
    _DialogHost(
      key: hostKey,
      orderId: orderId,
      warrantyDays: warrantyDays,
      existingDepartureDate: existingDepartureDate,
    ),
  );
  await tester.tap(find.text('Abrir entrega'));
  await tester.pumpAndSettle();
  return hostKey;
}

void main() {
  group('render', () {
    testWidgets('mostra título, OS e o prazo de garantia calculado', (
      tester,
    ) async {
      await _openDialog(tester, existingDepartureDate: DateTime(2026, 1, 1));

      expect(find.text('Confirmar entrega'), findsWidgets);
      expect(find.text('OS #1001'), findsOneWidget);
      final expiresAt = BrFormat.date(DateTime(2026, 4, 1));
      expect(
        find.text(
          'A garantia deste aparelho é de 90 dias e termina em $expiresAt. '
          'Confirmar a entrega?',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Após a entrega, o prazo de garantia não poderá mais ser editado.',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('orderDetails.confirmDelivery.message'),
        findsOneWidget,
      );
    });

    testWidgets('mostra mensagem sem garantia quando não há prazo', (
      tester,
    ) async {
      await _openDialog(tester, warrantyDays: null);

      expect(
        find.text('Esta OS está sem garantia. Confirmar a entrega?'),
        findsOneWidget,
      );
    });

    testWidgets('mostra mensagem sem garantia quando o prazo é zero', (
      tester,
    ) async {
      await _openDialog(tester, warrantyDays: 0);

      expect(
        find.text('Esta OS está sem garantia. Confirmar a entrega?'),
        findsOneWidget,
      );
    });
  });

  group('resultado', () {
    testWidgets('confirmar devolve true', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.confirmDelivery.confirm'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmDeliveryDialog), findsNothing);
      expect(hostKey.currentState!.result, isTrue);
    });

    testWidgets('cancelar devolve false', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.confirmDelivery.cancel'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, isFalse);
    });

    testWidgets('fechar pelo X devolve false', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.confirmDelivery.close'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, isFalse);
    });
  });
}
