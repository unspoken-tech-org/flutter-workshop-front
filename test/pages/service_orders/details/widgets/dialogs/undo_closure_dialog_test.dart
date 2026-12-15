import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/undo_closure_dialog.dart';

import '../../../../../support/widget_test_harness.dart';

class _DialogHost extends StatefulWidget {
  final StatusEnum currentStatus;
  final StatusEnum previousStatus;
  final Duration remaining;
  final int? restoredWarrantyDays;

  const _DialogHost({
    super.key,
    required this.currentStatus,
    required this.previousStatus,
    required this.remaining,
    this.restoredWarrantyDays,
  });

  @override
  State<_DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<_DialogHost> {
  bool? result;

  Future<void> _open() async {
    final selected = await UndoClosureDialog.show(
      context,
      orderId: 1001,
      remaining: widget.remaining,
      currentStatus: widget.currentStatus,
      previousStatus: widget.previousStatus,
      restoredWarrantyDays: widget.restoredWarrantyDays,
    );
    if (mounted) setState(() => result = selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: _open,
          child: const Text('Abrir desfazer'),
        ),
      ),
    );
  }
}

Future<GlobalKey<_DialogHostState>> _openDialog(
  WidgetTester tester, {
  StatusEnum currentStatus = StatusEnum.delivered,
  StatusEnum previousStatus = StatusEnum.ready,
  Duration remaining = const Duration(hours: 3, minutes: 5),
  int? restoredWarrantyDays = 90,
}) async {
  final hostKey = GlobalKey<_DialogHostState>();
  await pumpAppWidget(
    tester,
    _DialogHost(
      key: hostKey,
      currentStatus: currentStatus,
      previousStatus: previousStatus,
      remaining: remaining,
      restoredWarrantyDays: restoredWarrantyDays,
    ),
  );
  await tester.tap(find.text('Abrir desfazer'));
  await tester.pumpAndSettle();
  return hostKey;
}

void main() {
  group('render', () {
    testWidgets('mostra OS, janela restante e o que volta a valer', (
      tester,
    ) async {
      await _openDialog(tester);

      expect(find.text('Desfazer encerramento'), findsWidgets);
      expect(find.text('OS #1001 · Janela restante: 3h 05min'), findsOneWidget);
      expect(
        find.text('• O status da OS volta para "Pronto".'),
        findsOneWidget,
      );
      expect(
        find.text('• A data de saída será limpa automaticamente.'),
        findsOneWidget,
      );
      expect(
        find.text(
          '• Os campos operacionais e contatos voltam a ficar editáveis.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('prazo de garantia volta'), findsNothing);
    });

    testWidgets('descartado com garantia restaurada mostra o prazo', (
      tester,
    ) async {
      await _openDialog(
        tester,
        currentStatus: StatusEnum.disposed,
        restoredWarrantyDays: 90,
      );

      expect(
        find.text('• O prazo de garantia volta para 90 dias.'),
        findsOneWidget,
      );
    });

    testWidgets('descartado sem garantia mantém o aviso de sem garantia', (
      tester,
    ) async {
      await _openDialog(
        tester,
        currentStatus: StatusEnum.disposed,
        restoredWarrantyDays: null,
      );

      expect(
        find.text('• A OS permanece sem garantia (como antes do descarte).'),
        findsOneWidget,
      );
    });

    testWidgets('descartado com zero dias também fica sem garantia', (
      tester,
    ) async {
      await _openDialog(
        tester,
        currentStatus: StatusEnum.disposed,
        restoredWarrantyDays: 0,
      );

      expect(
        find.text('• A OS permanece sem garantia (como antes do descarte).'),
        findsOneWidget,
      );
    });
  });

  group('resultado', () {
    testWidgets('confirmar devolve true', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.undoClosure.confirm'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, isTrue);
    });

    testWidgets('cancelar devolve false', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.undoClosure.cancel'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, isFalse);
    });

    testWidgets('fechar pelo X devolve false', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.undoClosure.close'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, isFalse);
    });
  });
}
