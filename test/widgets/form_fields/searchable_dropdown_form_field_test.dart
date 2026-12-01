import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/widgets/form_fields/searchable_dropdown_form_field.dart';

Future<List<String>> _pumpField(
  WidgetTester tester, {
  required bool clearOnAccept,
}) async {
  final accepted = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 300,
            height: 80,
            child: SearchableDropdownFormField<String>(
              semanticsIdentifier: 'test.searchable',
              searchFn: (query) async => [
                'britania',
                'brastemp',
              ].where((e) => e.contains(query.toLowerCase())).toList(),
              getName: (item) => item,
              getId: (item) => item.hashCode,
              onAccept: accepted.add,
              clearOnAccept: clearOnAccept,
            ),
          ),
        ),
      ),
    ),
  );
  return accepted;
}

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextFormField), query);
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pumpAndSettle();
}

String _fieldText(WidgetTester tester) =>
    tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text;

void main() {
  group('seleção', () {
    testWidgets('padrão: mantém o nome escolhido e o botão de limpar', (
      tester,
    ) async {
      final accepted = await _pumpField(tester, clearOnAccept: false);

      await _search(tester, 'brit');
      await tester.tap(find.text('Britania'));
      await tester.pumpAndSettle();

      expect(accepted, ['britania']);
      expect(_fieldText(tester), 'Britania');
      expect(find.byIcon(Icons.close), findsOneWidget);
    });

    testWidgets('clearOnAccept: aceita o item e volta o campo para a busca', (
      tester,
    ) async {
      final accepted = await _pumpField(tester, clearOnAccept: true);

      await _search(tester, 'brit');
      await tester.tap(find.text('Britania'));
      await tester.pumpAndSettle();

      expect(accepted, ['britania']);
      expect(_fieldText(tester), isEmpty);
      expect(find.byIcon(Icons.close), findsNothing);
    });

    testWidgets('botão de limpar devolve o campo ao estado de busca', (
      tester,
    ) async {
      var cleared = 0;
      final accepted = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 300,
                height: 80,
                child: SearchableDropdownFormField<String>(
                  semanticsIdentifier: 'test.searchable',
                  searchFn: (query) async => ['britania'],
                  getName: (item) => item,
                  getId: (item) => item.hashCode,
                  onAccept: accepted.add,
                  onClear: () => cleared++,
                ),
              ),
            ),
          ),
        ),
      );

      await _search(tester, 'brit');
      await tester.tap(find.text('Britania'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.close), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(accepted, ['britania']);
      expect(cleared, 1);
      expect(_fieldText(tester), isEmpty);
      expect(find.byIcon(Icons.close), findsNothing);
    });
  });

  group('foco e toque', () {
    testWidgets('não seleciona todo o texto ao reabrir o foco do overlay', (
      tester,
    ) async {
      await _pumpField(tester, clearOnAccept: false);

      await _search(tester, 'brit');
      await tester.tap(find.text('Britania'));
      await tester.pumpAndSettle();

      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.selectAllOnFocus, isFalse);
    });

    testWidgets('tocar fora fecha o painel sem limpar o texto digitado', (
      tester,
    ) async {
      await _pumpField(tester, clearOnAccept: false);

      await _search(tester, 'brit');
      expect(find.text('Britania'), findsOneWidget);

      await tester.tapAt(const Offset(400, 500));
      await tester.pumpAndSettle();

      expect(find.text('Britania'), findsNothing);
      expect(_fieldText(tester), 'brit');
    });

    testWidgets('tocar no painel seleciona o item (sem timer de fechamento)', (
      tester,
    ) async {
      final accepted = await _pumpField(tester, clearOnAccept: true);

      await _search(tester, 'brit');
      await tester.tap(find.text('Britania'));
      await tester.pumpAndSettle();

      expect(accepted, ['britania']);
    });
  });

  group('teclado', () {
    testWidgets('setas destacam e Enter seleciona o item destacado', (
      tester,
    ) async {
      final accepted = await _pumpField(tester, clearOnAccept: true);

      await _search(tester, 'br');
      expect(find.text('Britania'), findsOneWidget);
      expect(find.text('Brastemp'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(accepted, ['brastemp']);
    });

    testWidgets('Escape fecha o painel', (tester) async {
      await _pumpField(tester, clearOnAccept: false);

      await _search(tester, 'br');
      expect(find.text('Britania'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('Britania'), findsNothing);
      expect(_fieldText(tester), 'br');
    });
  });

  group('resultado assíncrono', () {
    testWidgets('ignora resposta atrasada de query antiga', (tester) async {
      final pending = <String, Completer<List<String>>>{};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 300,
                height: 80,
                child: SearchableDropdownFormField<String>(
                  semanticsIdentifier: 'test.searchable',
                  searchFn: (query) {
                    final completer = Completer<List<String>>();
                    pending[query] = completer;
                    return completer.future;
                  },
                  getName: (item) => item,
                  getId: (item) => item.hashCode,
                  onAccept: (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'br');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.enterText(find.byType(TextFormField), 'brit');
      await tester.pump(const Duration(milliseconds: 350));

      pending['brit']!.complete(['Britania']);
      await tester.pumpAndSettle();
      expect(find.text('Britania'), findsOneWidget);

      pending['br']!.complete(['BR antigo']);
      await tester.pumpAndSettle();

      expect(find.text('Britania'), findsOneWidget);
      expect(find.text('BR antigo'), findsNothing);
    });
  });
}
