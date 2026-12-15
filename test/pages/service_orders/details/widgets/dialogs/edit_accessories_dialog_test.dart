import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/edit_accessories_dialog.dart';

import '../../../../../support/widget_test_harness.dart';

class _DialogHost extends StatefulWidget {
  final int orderId;
  final List<String> initialAccessories;
  final List<String> catalog;

  const _DialogHost({
    super.key,
    required this.orderId,
    required this.initialAccessories,
    this.catalog = const [],
  });

  @override
  State<_DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<_DialogHost> {
  List<String>? result;

  Future<void> _open() async {
    final selected = await EditAccessoriesDialog.show(
      context,
      orderId: widget.orderId,
      initialAccessories: widget.initialAccessories,
      catalog: widget.catalog,
    );
    if (mounted) setState(() => result = selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: _open,
          child: const Text('Abrir acessórios'),
        ),
      ),
    );
  }
}

Future<GlobalKey<_DialogHostState>> _openDialog(
  WidgetTester tester, {
  int orderId = 1001,
  List<String> initialAccessories = const ['Cabo de força', 'Controle remoto'],
  List<String> catalog = const [
    'Cabo de força',
    'Controle remoto',
    'Base de mesa',
    'Fonte externa',
    'Antena',
  ],
}) async {
  final hostKey = GlobalKey<_DialogHostState>();
  await pumpAppWidget(
    tester,
    _DialogHost(
      key: hostKey,
      orderId: orderId,
      initialAccessories: initialAccessories,
      catalog: catalog,
    ),
  );
  await tester.tap(find.text('Abrir acessórios'));
  await tester.pumpAndSettle();
  return hostKey;
}

void main() {
  group('render', () {
    testWidgets('mostra selecionados e sugestões do catálogo', (tester) async {
      await _openDialog(tester);

      expect(find.text('Editar acessórios'), findsOneWidget);
      expect(
        find.text('OS #1001 · Itens deixados com o aparelho'),
        findsOneWidget,
      );
      expect(find.text('SELECIONADOS (2)'), findsOneWidget);
      expect(find.text('Cabo de força'), findsOneWidget);
      expect(find.text('Controle remoto'), findsOneWidget);
      expect(find.text('SUGESTÕES RÁPIDAS'), findsOneWidget);
      expect(find.text('Base de mesa'), findsOneWidget);
      expect(find.text('Fonte externa'), findsOneWidget);
      expect(find.text('Antena'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('orderDetails.accessoriesDialog.search'),
        findsOneWidget,
      );
    });

    testWidgets('sem selecionados mostra o aviso de lista vazia', (
      tester,
    ) async {
      await _openDialog(tester, initialAccessories: const []);

      expect(find.text('SELECIONADOS (0)'), findsOneWidget);
      expect(find.text('Nenhum acessório selecionado.'), findsOneWidget);
    });
  });

  group('resultado', () {
    testWidgets('salvar sem alterações devolve a lista inicial', (
      tester,
    ) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.accessoriesDialog.save'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EditAccessoriesDialog), findsNothing);
      expect(hostKey.currentState!.result, [
        'Cabo de força',
        'Controle remoto',
      ]);
    });

    testWidgets('adicionar sugestão e salvar inclui o item na lista', (
      tester,
    ) async {
      final hostKey = await _openDialog(tester);

      await tester.tap(find.text('Base de mesa'));
      await tester.pumpAndSettle();
      expect(find.text('SELECIONADOS (3)'), findsOneWidget);

      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.accessoriesDialog.save'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, [
        'Cabo de força',
        'Controle remoto',
        'Base de mesa',
      ]);
    });

    testWidgets('remover selecionado atualiza a contagem e o resultado', (
      tester,
    ) async {
      final hostKey = await _openDialog(tester);
      final chip = tester.widget<InputChip>(
        find.widgetWithText(InputChip, 'Cabo de força'),
      );
      chip.onDeleted!();
      await tester.pumpAndSettle();

      expect(find.text('SELECIONADOS (1)'), findsOneWidget);
      expect(find.text('Cabo de força'), findsOneWidget); // sugestão
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.accessoriesDialog.save'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, ['Controle remoto']);
    });

    testWidgets('cancelar devolve null', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.accessoriesDialog.cancel'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, isNull);
    });

    testWidgets('fechar pelo X devolve null', (tester) async {
      final hostKey = await _openDialog(tester);
      await tester.tap(
        find.bySemanticsIdentifier('orderDetails.accessoriesDialog.close'),
      );
      await tester.pumpAndSettle();

      expect(hostKey.currentState!.result, isNull);
    });
  });
}
