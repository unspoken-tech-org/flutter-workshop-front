import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/models/types_brands_models/types_brands_models.dart';
import 'package:flutter_workshop_front/widgets/form_fields/type_brand_model_autocomplete_form_field.dart';

import '../../support/widget_test_harness.dart';
import '../../support/field_back_harness.dart';

void main() {
  _systemBackTests();
  group('findByNameKey', () {
    final types = [Type(idType: 1, type: 'Micro-ondas')];

    test('casa por name_key, ignorando caixa, acento e pontuação', () {
      for (final query in ['microondas', '  MICRO ONDAS ', 'Micro-Ondas']) {
        expect(
          findByNameKey(types, query, (t) => t.type)?.idType,
          1,
          reason: query,
        );
      }
    });

    test('não casa nomes diferentes nem consulta sem alfanumérico', () {
      expect(findByNameKey(types, 'micro', (t) => t.type), isNull);
      expect(findByNameKey(types, '--', (t) => t.type), isNull);
    });
  });

  group('TypeBrandModelAutocompleteFormField', () {
    Future<(List<Type>, List<String>)> pumpField(
      WidgetTester tester, {
      required List<Type> existing,
    }) async {
      final accepted = <Type>[];
      final created = <String>[];
      await pumpAppWidget(
        tester,
        Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 300,
              height: 100,
              child: TypeBrandModelAutocompleteFormField<Type>(
                semanticsIdentifier: 'test.type',
                searchFn: (_) async => existing,
                createFn: (name) async {
                  created.add(name);
                  return Type(idType: 99, type: name);
                },
                getName: (t) => t.type,
                getId: (t) => t.idType,
                onAccept: accepted.add,
              ),
            ),
          ),
        ),
      );
      return (accepted, created);
    }

    testWidgets(
      'nome que difere só na grafia seleciona o existente e não cria',
      (tester) async {
        final (accepted, created) = await pumpField(
          tester,
          existing: [Type(idType: 1, type: 'Micro-ondas')],
        );

        await tester.enterText(find.byType(TextFormField), 'microondas');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
        await tester.pump();

        // O existente aparece na lista e a opção "Criar novo" some.
        expect(find.textContaining('Micro'), findsOneWidget);
        expect(find.textContaining('Criar novo'), findsNothing);

        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        expect(created, isEmpty);
        expect(accepted.map((t) => t.idType), [1]);
      },
    );

    testWidgets('nome novo continua oferecendo e chamando a criação', (
      tester,
    ) async {
      final (accepted, created) = await pumpField(
        tester,
        existing: [Type(idType: 1, type: 'Micro-ondas')],
      );

      await tester.enterText(find.byType(TextFormField), 'Geladeira');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Criar novo'), findsOneWidget);
      await tester.tap(find.textContaining('Criar novo'));
      await tester.pump();
      await tester.pump();

      expect(created, ['Geladeira']);
      expect(accepted.single.idType, 99);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('não seleciona todo o texto ao reabrir o foco do overlay', (
      tester,
    ) async {
      await pumpField(tester, existing: const []);

      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.selectAllOnFocus, isFalse);
    });

    testWidgets('cada opção expõe o id estável e a criação usa .create', (
      tester,
    ) async {
      final (accepted, _) = await pumpField(
        tester,
        existing: [Type(idType: 1, type: 'Micro-ondas')],
      );

      await tester.enterText(find.byType(TextFormField), 'microondas');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('test.type.1'), findsOneWidget);
      expect(find.bySemanticsIdentifier('test.type.create'), findsNothing);

      await tester.tap(find.bySemanticsIdentifier('test.type.1'));
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('test.type.clear'), findsOneWidget);
      expect(accepted.single.idType, 1);
    });

    testWidgets('a opção de criação usa o identificador .create', (
      tester,
    ) async {
      await pumpField(tester, existing: const []);

      await tester.enterText(find.byType(TextFormField), 'Geladeira');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(find.bySemanticsIdentifier('test.type.create'), findsOneWidget);
    });

    testWidgets('Escape fecha o painel e preserva o texto digitado', (
      tester,
    ) async {
      await pumpField(tester, existing: [Type(idType: 1, type: 'Micro-ondas')]);

      await tester.enterText(find.byType(TextFormField), 'micro');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Micro-ondas'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('Micro-ondas'), findsNothing);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        'micro',
      );
    });

    testWidgets('desabilitar limpa texto, sugestões e painel', (tester) async {
      var enabled = true;
      late StateSetter setHostState;

      await pumpAppWidget(
        tester,
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 300,
                  height: 100,
                  child: TypeBrandModelAutocompleteFormField<Type>(
                    semanticsIdentifier: 'test.type',
                    enabled: enabled,
                    searchFn: (_) async => [
                      Type(idType: 1, type: 'Micro-ondas'),
                    ],
                    createFn: (name) async => Type(idType: 99, type: name),
                    getName: (t) => t.type,
                    getId: (t) => t.idType,
                    onAccept: (_) {},
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'micro');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Micro-ondas'), findsOneWidget);

      setHostState(() => enabled = false);
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        isEmpty,
      );
      expect(find.text('Micro-ondas'), findsNothing);
    });

    testWidgets('getSemanticsKey substitui o id na chave da opção', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 300,
              height: 100,
              child: TypeBrandModelAutocompleteFormField<Type>(
                semanticsIdentifier: 'test.type',
                searchFn: (_) async => [Type(idType: 1, type: 'Micro-ondas')],
                createFn: (name) async => Type(idType: 99, type: name),
                getName: (t) => t.type,
                getId: (t) => t.idType,
                getSemanticsKey: (t) => CatalogNameKey.of(t.type),
                onAccept: (_) {},
              ),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'micro');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsIdentifier('test.type.microondas'),
        findsOneWidget,
      );
    });

    testWidgets('selectedItem controla o modo de seleção do campo', (
      tester,
    ) async {
      final controller = TextEditingController();
      Type? selected;
      late StateSetter setHostState;

      await pumpAppWidget(
        tester,
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return SizedBox(
                width: 300,
                height: 100,
                child: TypeBrandModelAutocompleteFormField<Type>(
                  semanticsIdentifier: 'test.type',
                  selectedItem: selected,
                  controller: controller,
                  searchFn: (_) async => const [],
                  createFn: (name) async => Type(idType: 99, type: name),
                  getName: (t) => t.type,
                  getId: (t) => t.idType,
                  onAccept: (_) {},
                ),
              );
            },
          ),
        ),
      );

      expect(controller.text, isEmpty);

      setHostState(() => selected = Type(idType: 1, type: 'micro-ondas'));
      await tester.pumpAndSettle();

      expect(controller.text, 'Micro-ondas');
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).readOnly,
        isTrue,
      );
      expect(find.bySemanticsIdentifier('test.type.clear'), findsOneWidget);
    });

    testWidgets(
      'fieldValidator recebe o texto digitado; exigir seleção é regra do call site',
      (tester) async {
        final formKey = GlobalKey<FormState>();
        final accepted = <Type>[];

        await pumpAppWidget(
          tester,
          Scaffold(
            body: Form(
              key: formKey,
              child: Column(
                children: [
                  SizedBox(
                    width: 300,
                    height: 120,
                    child: TypeBrandModelAutocompleteFormField<Type>(
                      semanticsIdentifier: 'test.type',
                      searchFn: (_) async => const [],
                      createFn: (name) async => Type(idType: 99, type: name),
                      getName: (t) => t.type,
                      getId: (t) => t.idType,
                      onAccept: accepted.add,
                      fieldValidator: (value) => (value ?? '').trim().isEmpty
                          ? 'Informe o tipo'
                          : null,
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => formKey.currentState!.validate(),
                    child: const Text('Validar'),
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.enterText(find.byType(TextFormField), 'Geladeira');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Validar'));
        await tester.pumpAndSettle();

        expect(find.text('Informe o tipo'), findsNothing);
        expect(accepted, isEmpty);
      },
    );

    testWidgets('o fieldValidator marca o campo vazio', (tester) async {
      final formKey = GlobalKey<FormState>();

      await pumpAppWidget(
        tester,
        Scaffold(
          body: Form(
            key: formKey,
            child: Column(
              children: [
                SizedBox(
                  width: 300,
                  height: 120,
                  child: TypeBrandModelAutocompleteFormField<Type>(
                    semanticsIdentifier: 'test.type',
                    searchFn: (_) async => const [],
                    createFn: (name) async => Type(idType: 99, type: name),
                    getName: (t) => t.type,
                    getId: (t) => t.idType,
                    onAccept: (_) {},
                    fieldValidator: (value) =>
                        (value ?? '').trim().isEmpty ? 'Informe o tipo' : null,
                  ),
                ),
                ElevatedButton(
                  onPressed: () => formKey.currentState!.validate(),
                  child: const Text('Validar'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Validar'));
      await tester.pumpAndSettle();

      expect(find.text('Informe o tipo'), findsOneWidget);
    });

    testWidgets('ignora resposta atrasada de query antiga', (tester) async {
      final pending = <String, Completer<List<Type>>>{};

      await pumpAppWidget(
        tester,
        Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 300,
              height: 100,
              child: TypeBrandModelAutocompleteFormField<Type>(
                searchFn: (query) {
                  final completer = Completer<List<Type>>();
                  pending[query] = completer;
                  return completer.future;
                },
                createFn: (name) async => Type(idType: 99, type: name),
                getName: (item) => item.type,
                getId: (item) => item.idType,
                onAccept: (_) {},
              ),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'sam');
      await tester.pump(const Duration(milliseconds: 350));
      expect(pending.containsKey('sam'), true);

      await tester.enterText(find.byType(TextFormField), 'lg');
      await tester.pump(const Duration(milliseconds: 350));
      expect(pending.containsKey('lg'), true);

      // Resposta mais nova chega primeiro
      pending['lg']!.complete([Type(idType: 2, type: 'LG OLED')]);
      await tester.pumpAndSettle();
      expect(find.text('LG OLED'), findsOneWidget);

      // Resposta antiga ('sam') chega atrasada: não sobrescreve 'LG OLED'
      pending['sam']!.complete([Type(idType: 1, type: 'Samsung Old')]);
      await tester.pumpAndSettle();

      expect(find.text('LG OLED'), findsOneWidget);
      expect(find.text('Samsung Old'), findsNothing);
    });
  });

  group('helper, foco/toque e OverlayPortal', () {
    Future<List<String>> pumpForInteraction(
      WidgetTester tester, {
      required TextEditingController controller,
      required List<String> queries,
      Type? selectedItem,
      bool searchOnFocus = true,
      String? labelTypeHint,
      Size size = const Size(360, 640),
      TextScaler? textScaler,
    }) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: TypeBrandModelAutocompleteFormField<Type>(
                semanticsIdentifier: 'test.type',
                controller: controller,
                selectedItem: selectedItem,
                searchOnFocus: searchOnFocus,
                labelTypeHint: labelTypeHint,
                searchFn: (query) async {
                  queries.add(query);
                  return [
                    for (var i = 1; i <= 20; i++)
                      Type(idType: i, type: 'Tipo $i'),
                  ];
                },
                createFn: (name) async => Type(idType: 99, type: name),
                getName: (t) => t.type,
                getId: (t) => t.idType,
                onAccept: (_) {},
              ),
            ),
          ),
        ),
        surfaceSize: size,
        textScaler: textScaler,
      );
      await tester.pumpAndSettle();
      return queries;
    }

    testWidgets(
      'mostra helper na consulta sem seleção e esconde ao selecionar',
      (tester) async {
        final queries = <String>[];
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        await pumpForInteraction(
          tester,
          controller: controller,
          queries: queries,
        );

        expect(find.textContaining('Texto digitado é consulta'), findsNothing);

        await tester.enterText(find.byType(TextFormField), 'Tipo');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Texto digitado é consulta'),
          findsOneWidget,
        );

        await tester.tap(
          find.bySemanticsIdentifier('test.type.1'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Texto digitado é consulta'), findsNothing);
        expect(controller.text, 'Tipo 1');
      },
    );

    testWidgets('mostra a dica de labelType no tipo vazio (WORKS-166)', (
      tester,
    ) async {
      final queries = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpForInteraction(
        tester,
        controller: controller,
        queries: queries,
        labelTypeHint: 'Purificador de água',
      );

      expect(
        find.text(
          'Lido na etiqueta: "Purificador de água" — não está no catálogo.',
        ),
        findsOneWidget,
      );
      expect(queries, isEmpty);
    });

    testWidgets('busca ao focar/tocar só com texto e sem seleção', (
      tester,
    ) async {
      final queries = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpForInteraction(
        tester,
        controller: controller,
        queries: queries,
      );
      final field = find.byType(TextFormField);

      // Campo vazio: tocar não busca nem abre painel.
      await tester.tap(field);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(queries, isEmpty);
      expect(find.bySemanticsIdentifier('test.type.1'), findsNothing);

      // Texto preenchido programaticamente (ex.: scan) não busca ao digitar.
      controller.text = 'Tipo';
      await tester.pump();
      expect(queries, isEmpty);

      await tester.tap(field);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(queries, ['Tipo']);
      expect(find.bySemanticsIdentifier('test.type.1'), findsOneWidget);

      // Painel já aberto para a mesma consulta: o toque o mantém.
      await tester.tap(field);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(queries, ['Tipo']);

      // Fechado (Escape), o próximo toque refaz a busca.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.bySemanticsIdentifier('test.type.1'), findsNothing);
      await tester.tap(field);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(queries, ['Tipo', 'Tipo']);
    });

    testWidgets('item selecionado não busca ao tocar', (tester) async {
      final queries = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpForInteraction(
        tester,
        controller: controller,
        queries: queries,
        selectedItem: Type(idType: 1, type: 'Tipo 1'),
      );

      await tester.tap(find.byType(TextFormField));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(queries, isEmpty);
      expect(find.bySemanticsIdentifier('test.type.1'), findsNothing);
    });

    testWidgets('flag searchOnFocus desligada não busca texto do scan', (
      tester,
    ) async {
      final queries = <String>[];
      final controller = TextEditingController(text: 'Geladeira');
      addTearDown(controller.dispose);
      await pumpForInteraction(
        tester,
        controller: controller,
        queries: queries,
        searchOnFocus: false,
      );

      await tester.tap(find.byType(TextFormField));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(queries, isEmpty);
      expect(find.bySemanticsIdentifier('test.type.create'), findsNothing);
    });

    testWidgets('painel fica abaixo do helper com altura máxima de 200 px', (
      tester,
    ) async {
      final queries = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpForInteraction(
        tester,
        controller: controller,
        queries: queries,
        size: const Size(360, 640),
      );

      await tester.enterText(find.byType(TextFormField), 'Tipo');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      final helper = find.textContaining('Texto digitado é consulta');
      expect(helper, findsOneWidget);
      final option = find.bySemanticsIdentifier('test.type.1');
      expect(option, findsOneWidget);
      expect(
        tester.getRect(option).top,
        greaterThanOrEqualTo(tester.getRect(helper).bottom - 0.5),
      );

      final scrollable = find.ancestor(
        of: find.text('Tipo 1'),
        matching: find.byType(SingleChildScrollView),
      );
      final viewport = tester.getRect(scrollable.first);
      expect(viewport.height, lessThanOrEqualTo(200.01));
      final position = Scrollable.of(
        tester.element(find.text('Tipo 1')),
      ).position;
      expect(position.maxScrollExtent, greaterThan(0));
    });

    testWidgets('360 px com fonte 2.0 não dá overflow no helper e painel', (
      tester,
    ) async {
      final queries = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpForInteraction(
        tester,
        controller: controller,
        queries: queries,
        size: const Size(360, 640),
        textScaler: const TextScaler.linear(2.0),
      );

      await tester.enterText(find.byType(TextFormField), 'Tipo');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Texto digitado é consulta'), findsOneWidget);
      expect(find.bySemanticsIdentifier('test.type.1'), findsOneWidget);
    });
  });
}

void _systemBackTests() {
  testWidgets(
    'com a lista aberta, voltar do sistema fecha só a lista e mantém o texto',
    (tester) async {
      await pumpFieldOnRoute(
        tester,
        TypeBrandModelAutocompleteFormField<Type>(
          semanticsIdentifier: 'test.type',
          searchFn: (query) async => [Type(idType: 1, type: 'Micro-ondas')]
              .where((t) => t.type.toLowerCase().contains(query.toLowerCase()))
              .toList(),
          createFn: (name) async => Type(idType: 99, type: name),
          getName: (t) => t.type,
          getId: (t) => t.idType,
          onAccept: (_) {},
        ),
      );
      await tester.enterText(find.byType(EditableText), 'micro');
      await tester.pumpAndSettle();
      expect(find.text('Micro-ondas'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Micro-ondas'), findsNothing);
      expect(find.text('raiz'), findsNothing);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'micro',
      );
    },
  );
}
