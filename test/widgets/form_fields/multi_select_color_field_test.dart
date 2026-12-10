import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/widgets/form_fields/multi_select_color_field.dart';

import '../../support/widget_test_harness.dart';
import '../../support/field_back_harness.dart';

class _ColorFieldHost extends StatefulWidget {
  final List<ColorModel> suggestions;
  final List<String> createdNames;
  final List<ColorModel> addedColors;
  final String Function(ColorModel color)? getSemanticsKey;
  final String? Function(List<ColorModel> colors)? fieldValidator;
  final GlobalKey<FormState>? formKey;

  const _ColorFieldHost({
    required this.suggestions,
    required this.createdNames,
    required this.addedColors,
    this.getSemanticsKey,
    this.fieldValidator,
    this.formKey,
  });

  @override
  State<_ColorFieldHost> createState() => _ColorFieldHostState();
}

class _ColorFieldHostState extends State<_ColorFieldHost> {
  final List<ColorModel> _selected = [];
  int _nextId = 100;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Form(
        key: widget.formKey,
        child: Column(
          children: [
            SizedBox(
              width: 320,
              height: 240,
              child: MultiSelectColorField(
                semanticsIdentifier: 'test.colors',
                suggestions: widget.suggestions,
                selectedColors: _selected,
                getSemanticsKey: widget.getSemanticsKey,
                fieldValidator: widget.fieldValidator,
                onCreateColor: (name) async {
                  widget.createdNames.add(name);
                  return ColorModel(idColor: _nextId++, color: name);
                },
                onColorAdded: (color) {
                  widget.addedColors.add(color);
                  setState(() => _selected.add(color));
                },
                onColorRemoved: (color) {
                  setState(
                    () => _selected.removeWhere((c) => c.color == color.color),
                  );
                },
              ),
            ),
            if (widget.formKey != null)
              ElevatedButton(
                onPressed: () => widget.formKey!.currentState!.validate(),
                child: const Text('Validar'),
              ),
          ],
        ),
      ),
    );
  }
}

String _fieldText(WidgetTester tester) =>
    tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text;

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextFormField), query);
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pumpAndSettle();
}

void main() {
  _systemBackTests();
  final suggestions = [
    ColorModel(idColor: 7, color: 'Preto'),
    ColorModel(idColor: 9, color: 'Branco'),
  ];

  group('semântica por opção', () {
    testWidgets('usa idColor por padrão', (tester) async {
      final created = <String>[];
      final added = <ColorModel>[];
      await pumpAppWidget(
        tester,
        _ColorFieldHost(
          suggestions: suggestions,
          createdNames: created,
          addedColors: added,
        ),
      );

      await _search(tester, 'pre');

      expect(find.bySemanticsIdentifier('test.colors.7'), findsOneWidget);

      await tester.tap(find.bySemanticsIdentifier('test.colors.7'));
      await tester.pumpAndSettle();

      expect(added.single.color, 'Preto');
    });

    testWidgets('getSemanticsKey substitui o idColor', (tester) async {
      final created = <String>[];
      final added = <ColorModel>[];
      await pumpAppWidget(
        tester,
        _ColorFieldHost(
          suggestions: suggestions,
          createdNames: created,
          addedColors: added,
          getSemanticsKey: (color) => CatalogNameKey.of(color.color),
        ),
      );

      await _search(tester, 'bran');

      expect(find.bySemanticsIdentifier('test.colors.branco'), findsOneWidget);
    });

    testWidgets('a opção de criação usa a chave fixa create', (tester) async {
      final created = <String>[];
      final added = <ColorModel>[];
      await pumpAppWidget(
        tester,
        _ColorFieldHost(
          suggestions: suggestions,
          createdNames: created,
          addedColors: added,
        ),
      );

      await _search(tester, 'verde');

      expect(find.bySemanticsIdentifier('test.colors.create'), findsOneWidget);
      expect(find.text('Criar nova cor: "Verde"'), findsOneWidget);
    });
  });

  group('criar novo', () {
    testWidgets('tocar cria a cor local, adiciona e limpa a consulta', (
      tester,
    ) async {
      final created = <String>[];
      final added = <ColorModel>[];
      await pumpAppWidget(
        tester,
        _ColorFieldHost(
          suggestions: suggestions,
          createdNames: created,
          addedColors: added,
        ),
      );

      await _search(tester, 'verde');
      await tester.tap(find.text('Criar nova cor: "Verde"'));
      await tester.pumpAndSettle();

      expect(created, ['verde']);
      expect(added.single.color, 'verde');
      expect(find.text('Verde'), findsOneWidget);
      expect(_fieldText(tester), isEmpty);
    });

    testWidgets('Enter cria quando a consulta não casa com uma cor', (
      tester,
    ) async {
      final created = <String>[];
      final added = <ColorModel>[];
      await pumpAppWidget(
        tester,
        _ColorFieldHost(
          suggestions: suggestions,
          createdNames: created,
          addedColors: added,
        ),
      );

      await _search(tester, 'verde');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(created, ['verde']);
      expect(added.single.color, 'verde');
    });

    testWidgets('não oferece criar para uma cor já cadastrada', (tester) async {
      final created = <String>[];
      final added = <ColorModel>[];
      await pumpAppWidget(
        tester,
        _ColorFieldHost(
          suggestions: suggestions,
          createdNames: created,
          addedColors: added,
        ),
      );

      await _search(tester, 'preto');

      expect(find.text('Preto'), findsOneWidget);
      expect(find.textContaining('Criar nova cor'), findsNothing);
    });

    testWidgets('Escape fecha o painel e preserva o texto digitado', (
      tester,
    ) async {
      final created = <String>[];
      final added = <ColorModel>[];
      await pumpAppWidget(
        tester,
        _ColorFieldHost(
          suggestions: suggestions,
          createdNames: created,
          addedColors: added,
        ),
      );

      await _search(tester, 'preto');
      expect(find.text('Preto'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('Preto'), findsNothing);
      expect(_fieldText(tester), 'preto');
    });
  });

  group('validação', () {
    testWidgets('fieldValidator recebe a seleção e marca a lista vazia', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      final created = <String>[];
      final added = <ColorModel>[];
      await pumpAppWidget(
        tester,
        _ColorFieldHost(
          suggestions: suggestions,
          createdNames: created,
          addedColors: added,
          formKey: formKey,
          fieldValidator: (colors) =>
              colors.isEmpty ? 'Selecione ao menos uma cor' : null,
        ),
      );

      await tester.tap(find.text('Validar'));
      await tester.pumpAndSettle();

      expect(find.text('Selecione ao menos uma cor'), findsOneWidget);
    });

    testWidgets('seleção válida não mostra erro', (tester) async {
      final formKey = GlobalKey<FormState>();
      final created = <String>[];
      final added = <ColorModel>[];
      await pumpAppWidget(
        tester,
        _ColorFieldHost(
          suggestions: suggestions,
          createdNames: created,
          addedColors: added,
          formKey: formKey,
          fieldValidator: (colors) =>
              colors.isEmpty ? 'Selecione ao menos uma cor' : null,
        ),
      );

      await _search(tester, 'pre');
      await tester.tap(find.text('Preto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Validar'));
      await tester.pumpAndSettle();

      expect(find.text('Selecione ao menos uma cor'), findsNothing);
    });
  });
}

void _systemBackTests() {
  testWidgets(
    'com a lista aberta, voltar do sistema fecha só a lista e mantém o texto',
    (tester) async {
      await pumpFieldOnRoute(
        tester,
        _ColorFieldHost(
          suggestions: [ColorModel(idColor: 1, color: 'Azul')],
          createdNames: const [],
          addedColors: const [],
        ),
        height: 400,
      );
      await tester.enterText(find.byType(EditableText), 'az');
      await tester.pumpAndSettle();
      expect(find.text('Azul'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Azul'), findsNothing);
      expect(find.text('raiz'), findsNothing);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'az',
      );
    },
  );
}
