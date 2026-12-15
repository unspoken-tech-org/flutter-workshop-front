import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/reclassify_revision_dialog.dart';

import '../../../../../support/widget_test_harness.dart';

DeviceOrderHistoryItem _origin({
  int orderId = 842,
  DateTime? departureDate,
  int? warrantyDays,
}) => DeviceOrderHistoryItem(
  orderId: orderId,
  status: StatusEnum.delivered,
  isRevision: false,
  hasUrgency: false,
  problem: 'Atualização de firmware',
  diagnosis: 'Firmware corrompido',
  technicianName: 'Carlos',
  entryDate: DateTime(2026, 3, 10),
  departureDate: departureDate ?? DateTime(2100, 1, 1),
  serviceValue: const Money.fromCents(12000),
  warrantyDays: warrantyDays ?? 365,
);

class _DialogHost extends StatefulWidget {
  final bool currentIsRevision;
  final DeviceOrderHistoryItem? originOrder;

  const _DialogHost({
    super.key,
    required this.currentIsRevision,
    this.originOrder,
  });

  @override
  State<_DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<_DialogHost> {
  bool? result;

  Future<void> _open() async {
    final selected = await ReclassifyRevisionDialog.show(
      context,
      orderId: 1001,
      currentIsRevision: widget.currentIsRevision,
      originOrder: widget.originOrder,
    );
    if (mounted) setState(() => result = selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: _open,
          child: const Text('Abrir revisão'),
        ),
      ),
    );
  }
}

Future<GlobalKey<_DialogHostState>> _openDialog(
  WidgetTester tester, {
  bool currentIsRevision = false,
  DeviceOrderHistoryItem? originOrder,
}) async {
  final hostKey = GlobalKey<_DialogHostState>();
  await pumpAppWidget(
    tester,
    _DialogHost(
      key: hostKey,
      currentIsRevision: currentIsRevision,
      originOrder: originOrder,
    ),
  );
  await tester.tap(find.text('Abrir revisão'));
  await tester.pumpAndSettle();
  return hostKey;
}

void main() {
  group('marcar como revisão', () {
    testWidgets('origem dentro da garantia não mostra aviso e confirma true', (
      tester,
    ) async {
      final hostKey = await _openDialog(
        tester,
        originOrder: _origin(
          departureDate: DateTime(2099, 1, 1),
          warrantyDays: 365,
        ),
      );

      expect(find.text('Marcar como revisão'), findsOneWidget);
      expect(
        find.text('OS-1001 passará a ser tratada como revisão'),
        findsOneWidget,
      );
      expect(find.textContaining('A garantia venceu'), findsNothing);
      expect(find.textContaining('não tinha garantia'), findsNothing);
      expect(
        find.text('Esta OS passa a ser classificada como revisão em garantia.'),
        findsOneWidget,
      );

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.reclassifyRevision.confirm'),
      );
      await tester.pumpAndSettle();
      expect(hostKey.currentState!.result, isTrue);
    });

    testWidgets('garantia vencida mostra aviso e confirma mesmo assim', (
      tester,
    ) async {
      final hostKey = await _openDialog(
        tester,
        originOrder: _origin(
          departureDate: DateTime(2000, 1, 1),
          warrantyDays: 90,
        ),
      );

      final expiredAt = BrFormat.date(
        DateTime(2000, 1, 1).add(const Duration(days: 90)),
      );
      expect(
        find.text(
          'A garantia venceu em $expiredAt. Marcar como revisão mesmo assim?',
        ),
        findsOneWidget,
      );
      expect(find.text('Marcar mesmo assim'), findsOneWidget);

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.reclassifyRevision.confirm'),
      );
      await tester.pumpAndSettle();
      expect(hostKey.currentState!.result, isTrue);
    });

    testWidgets('origem sem garantia mostra aviso e confirma', (tester) async {
      final hostKey = await _openDialog(
        tester,
        originOrder: DeviceOrderHistoryItem(
          orderId: 842,
          status: StatusEnum.delivered,
          isRevision: false,
          hasUrgency: false,
          problem: 'Sem garantia',
          diagnosis: 'Teste',
          technicianName: 'Carlos',
          entryDate: DateTime(2026, 3, 10),
          serviceValue: Money.zero,
        ),
      );

      expect(
        find.text(
          'A OS de origem (OS-0842) não tinha garantia. Marcar como revisão '
          'mesmo assim?',
        ),
        findsOneWidget,
      );
      expect(find.text('Marcar mesmo assim'), findsOneWidget);

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.reclassifyRevision.confirm'),
      );
      await tester.pumpAndSettle();
      expect(hostKey.currentState!.result, isTrue);
    });

    testWidgets('sem OS de origem não mostra aviso de garantia', (
      tester,
    ) async {
      await _openDialog(tester);

      expect(find.textContaining('A garantia venceu'), findsNothing);
      expect(find.textContaining('não tinha garantia'), findsNothing);
      expect(find.text('Confirmar revisão'), findsOneWidget);
    });
  });

  testWidgets('remover marcação mostra impacto e confirma true', (
    tester,
  ) async {
    final hostKey = await _openDialog(tester, currentIsRevision: true);

    expect(find.text('Remover marcação de revisão'), findsOneWidget);
    expect(
      find.text('OS-1001 deixará de ser tratada como revisão'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Esta OS deixa de ser uma revisão sem cobrança e passa a ser uma OS '
        'cobrável.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tornar OS cobrável'), findsOneWidget);

    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.reclassifyRevision.confirm'),
    );
    await tester.pumpAndSettle();
    expect(hostKey.currentState!.result, isTrue);
  });

  group('cancelar', () {
    testWidgets('botão Cancelar devolve false', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.reclassifyRevision.cancel'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, isFalse);
    });

    testWidgets('fechar pelo X devolve false', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.reclassifyRevision.close'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, isFalse);
    });
  });
}
