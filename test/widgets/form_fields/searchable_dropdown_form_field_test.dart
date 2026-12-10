import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/widgets/form_fields/searchable_dropdown_form_field.dart';
import '../../support/field_back_harness.dart';

Future<List<String>> _pumpField(
  WidgetTester tester, {
  required bool clearOnAccept,
  void Function(String name)? onCreate,
  bool Function(String query)? canCreate,
  String createLabel = 'Criar novo',
  String Function(String item)? getSemanticsKey,
  bool enabled = true,
  String? Function(String? value)? fieldValidator,
  VoidCallback? onClear,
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
              enabled: enabled,
              searchFn: (query) async => [
                'britania',
                'brastemp',
              ].where((e) => e.contains(query.toLowerCase())).toList(),
              getName: (item) => item,
              getId: (item) => item.hashCode,
              getSemanticsKey: getSemanticsKey,
              createLabel: createLabel,
              onCreate: onCreate,
              canCreate: canCreate,
              fieldValidator: fieldValidator,
              onAccept: accepted.add,
              onClear: onClear,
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
  _systemBackTests();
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

    testWidgets('seta para cima sem destaque vai para a última opção', (
      tester,
    ) async {
      final accepted = await _pumpField(tester, clearOnAccept: true);

      await _search(tester, 'br');
      expect(find.text('Brastemp'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(accepted, ['brastemp']);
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

  group('semântica por opção', () {
    testWidgets('cada opção usa a chave estável de getSemanticsKey', (
      tester,
    ) async {
      final accepted = await _pumpField(
        tester,
        clearOnAccept: false,
        getSemanticsKey: (item) => item,
      );

      await _search(tester, 'br');

      expect(
        find.bySemanticsIdentifier('test.searchable.britania'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('test.searchable.brastemp'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsIdentifier('test.searchable.brastemp'));
      await tester.pumpAndSettle();

      expect(accepted, ['brastemp']);
      expect(_fieldText(tester), 'Brastemp');
    });

    testWidgets('sem getSemanticsKey a chave é o getId do item', (
      tester,
    ) async {
      await _pumpField(tester, clearOnAccept: false);

      await _search(tester, 'br');

      expect(
        find.bySemanticsIdentifier('test.searchable.${'britania'.hashCode}'),
        findsOneWidget,
      );
    });

    testWidgets('a opção de criação usa a chave fixa create', (tester) async {
      await _pumpField(
        tester,
        clearOnAccept: true,
        onCreate: (_) {},
        getSemanticsKey: (item) => item,
      );

      await _search(tester, 'geladeira');

      expect(find.bySemanticsIdentifier('test.searchable.create'), findsOne);
      expect(find.text('Criar novo: "Geladeira"'), findsOneWidget);
    });

    testWidgets('o botão .clear mantém o identificador atual', (tester) async {
      await _pumpField(tester, clearOnAccept: true);

      await _search(tester, 'br');

      expect(find.bySemanticsIdentifier('test.searchable.clear'), findsOne);
    });
  });

  group('criar novo', () {
    testWidgets('tocar na opção cria, avisa onCreate e limpa a consulta', (
      tester,
    ) async {
      final created = <String>[];
      final accepted = await _pumpField(
        tester,
        clearOnAccept: true,
        onCreate: created.add,
      );

      await _search(tester, 'geladeira');
      await tester.tap(find.text('Criar novo: "Geladeira"'));
      await tester.pumpAndSettle();

      expect(created, ['geladeira']);
      expect(accepted, isEmpty);
      expect(_fieldText(tester), isEmpty);
    });

    testWidgets('Enter cria quando a busca não devolve opções', (tester) async {
      final created = <String>[];
      await _pumpField(tester, clearOnAccept: true, onCreate: created.add);

      await _search(tester, 'geladeira');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(created, ['geladeira']);
      expect(_fieldText(tester), isEmpty);
    });

    testWidgets('não cria antes de a busca responder', (tester) async {
      final created = <String>[];
      await _pumpField(tester, clearOnAccept: true, onCreate: created.add);

      await tester.enterText(find.byType(TextFormField), 'geladeira');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(
        created,
        isEmpty,
        reason: 'Enter antes do debounce não pode criar um prefixo',
      );

      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('Criar novo: "Geladeira"'), findsOneWidget);

      await tester.tap(find.text('Criar novo: "Geladeira"'));
      await tester.pumpAndSettle();

      expect(created, ['geladeira']);
    });

    testWidgets('não oferece criar quando o nome já existe no resultado', (
      tester,
    ) async {
      final created = <String>[];
      await _pumpField(tester, clearOnAccept: true, onCreate: created.add);

      await _search(tester, 'britania');

      expect(find.text('Britania'), findsOneWidget);
      expect(find.textContaining('Criar novo'), findsNothing);
    });

    testWidgets('canCreate esconde a criação para consultas conhecidas', (
      tester,
    ) async {
      await _pumpField(
        tester,
        clearOnAccept: true,
        onCreate: (_) {},
        canCreate: (_) => false,
      );

      await _search(tester, 'geladeira');

      expect(find.textContaining('Criar novo'), findsNothing);
    });

    testWidgets('respeita createLabel e normaliza a consulta', (tester) async {
      final created = <String>[];
      await _pumpField(
        tester,
        clearOnAccept: true,
        createLabel: 'Criar novo acessório',
        onCreate: created.add,
      );

      await _search(tester, '  cabo hdmi  ');

      expect(find.text('Criar novo acessório: "Cabo Hdmi"'), findsOneWidget);
      await tester.tap(find.text('Criar novo acessório: "Cabo Hdmi"'));
      await tester.pumpAndSettle();

      expect(created, ['cabo hdmi']);
    });
  });

  group('validação', () {
    testWidgets('fieldValidator marca o texto vazio', (tester) async {
      final formKey = GlobalKey<FormState>();
      var validations = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: Column(
                children: [
                  SizedBox(
                    width: 300,
                    height: 120,
                    child: SearchableDropdownFormField<String>(
                      semanticsIdentifier: 'test.searchable',
                      searchFn: (_) async => const [],
                      getName: (item) => item,
                      getId: (item) => item.hashCode,
                      fieldValidator: (value) => (value ?? '').trim().isEmpty
                          ? 'Informe um item'
                          : null,
                      onAccept: (_) {},
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      validations++;
                      formKey.currentState!.validate();
                    },
                    child: const Text('Validar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Validar'));
      await tester.pumpAndSettle();

      expect(validations, 1);
      expect(find.text('Informe um item'), findsOneWidget);
    });
  });

  group('limpeza e reset', () {
    testWidgets('.clear aparece com texto digitado e limpa a consulta', (
      tester,
    ) async {
      var cleared = 0;
      await _pumpField(tester, clearOnAccept: true, onClear: () => cleared++);

      await _search(tester, 'brit');

      final clearButton = find.bySemanticsIdentifier('test.searchable.clear');
      expect(clearButton, findsOneWidget);

      await tester.tap(clearButton);
      await tester.pumpAndSettle();

      expect(cleared, 1);
      expect(_fieldText(tester), isEmpty);
      expect(clearButton, findsNothing);
    });

    testWidgets('desabilitar limpa texto, sugestões e painel', (tester) async {
      var enabled = true;
      late StateSetter setHostState;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: 300,
                    height: 80,
                    child: SearchableDropdownFormField<String>(
                      semanticsIdentifier: 'test.searchable',
                      enabled: enabled,
                      searchFn: (query) async => ['britania'],
                      getName: (item) => item,
                      getId: (item) => item.hashCode,
                      onAccept: (_) {},
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      await _search(tester, 'brit');
      expect(find.text('Britania'), findsOneWidget);

      setHostState(() => enabled = false);
      await tester.pumpAndSettle();

      expect(_fieldText(tester), isEmpty);
      expect(find.text('Britania'), findsNothing);
    });
  });
}

void _systemBackTests() {
  testWidgets(
    'com a lista aberta, voltar do sistema fecha só a lista e mantém o texto',
    (tester) async {
      await pumpFieldOnRoute(
        tester,
        SearchableDropdownFormField<String>(
          semanticsIdentifier: 'test.searchable',
          searchFn: (query) async => [
            'britania',
            'brastemp',
          ].where((e) => e.contains(query.toLowerCase())).toList(),
          getName: (item) => item,
          getId: (item) => item.hashCode,
          onAccept: (_) {},
          createLabel: 'Criar novo',
          onCreate: (_) {},
          canCreate: (_) => false,
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'bri');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Britania'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Britania'), findsNothing);
      expect(find.text('raiz'), findsNothing);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'bri',
      );
    },
  );
}
