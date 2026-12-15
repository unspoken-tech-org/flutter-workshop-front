import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/types_brands_models/catalog_similarity.dart';
import 'package:flutter_workshop_front/widgets/form_fields/similar_catalog_dialog.dart';

import '../../support/widget_test_harness.dart';

void main() {
  const electrolux = CatalogMatch(id: 12, name: 'electrolux', deviceCount: 873);
  const eletro = CatalogMatch(id: 3, name: 'eletro', deviceCount: 1);

  Future<List<SimilarCatalogChoice?>> openDialog(
    WidgetTester tester, {
    CatalogKind kind = CatalogKind.brand,
    List<CatalogMatch> options = const [electrolux, eletro],
    Size surfaceSize = const Size(1280, 900),
    String typedName = 'eletrolux',
    bool open = true,
  }) async {
    final choices = <SimilarCatalogChoice?>[];
    await pumpAppWidget(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            autofocus: true,
            onPressed: () async => choices.add(
              await SimilarCatalogDialog.show(
                context,
                kind: kind,
                typedName: typedName,
                options: options,
                semanticsPrefix: 'test.similar',
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
      surfaceSize: surfaceSize,
    );
    await tester.pump();
    if (!open) return choices;
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return choices;
  }

  int? usedId(List<SimilarCatalogChoice?> choices) =>
      (choices.single! as UseSimilarCatalogItem).match.id;

  for (final (kind, title, question, action) in [
    (CatalogKind.type, 'Já existe um tipo parecido', 'É este?', 'Usar este'),
    (CatalogKind.brand, 'Já existe uma marca parecida', 'É esta?', 'Usar esta'),
    (CatalogKind.model, 'Já existe um modelo parecido', 'É este?', 'Usar este'),
  ]) {
    testWidgets('textos para ${kind.name}', (tester) async {
      await openDialog(tester, kind: kind, options: const [electrolux]);

      expect(find.text(title), findsOneWidget);
      expect(find.text('Você digitou “Eletrolux”. $question'), findsOneWidget);
      expect(find.text(action), findsOneWidget);
      expect(find.text('Criar "Eletrolux" mesmo assim'), findsOneWidget);
    });
  }

  testWidgets('quantidade de aparelhos no singular e no plural', (
    tester,
  ) async {
    await openDialog(tester);

    expect(find.text('873 aparelhos'), findsOneWidget);
    expect(find.text('1 aparelho'), findsOneWidget);
  });

  testWidgets('Enter usa a primeira opção, que abre com o foco', (
    tester,
  ) async {
    final choices = await openDialog(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(usedId(choices), 12);
  });

  for (final key in [LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.tab]) {
    testWidgets('${key.keyLabel} leva à outra opção e Enter usa essa', (
      tester,
    ) async {
      final choices = await openDialog(tester);

      await tester.sendKeyEvent(key);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(usedId(choices), 3);
    });
  }

  testWidgets('seta para cima volta à opção anterior', (tester) async {
    final choices = await openDialog(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(usedId(choices), 12);
  });

  testWidgets('repetição do Enter ainda pressionado não escolhe', (
    tester,
  ) async {
    final choices = await openDialog(tester, open: false);

    // Enter abre o aviso e continua pressionado.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('test.similar'), findsOneWidget);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(choices, isEmpty);
    expect(find.bySemanticsIdentifier('test.similar'), findsOneWidget);
  });

  testWidgets('escolha repetida não fecha também a página', (tester) async {
    final choices = await openDialog(tester);

    // Chamadas diretas: o Navigator já absorve o segundo toque simulado.
    final option = tester.widget<SimilarCatalogOptionCard>(
      find.byType(SimilarCatalogOptionCard).first,
    );
    option.onUse();
    option.onUse();
    await tester.pumpAndSettle();

    expect(usedId(choices), 12);
    expect(find.text('abrir'), findsOneWidget);
  });

  testWidgets('Criar mesmo assim devolve CreateCatalogItemAnyway', (
    tester,
  ) async {
    final choices = await openDialog(tester);

    await tester.tap(find.bySemanticsIdentifier('test.similar.createAnyway'));
    await tester.pumpAndSettle();

    expect(choices.single, isA<CreateCatalogItemAnyway>());
  });

  testWidgets('fechar sem decidir devolve null', (tester) async {
    final choices = await openDialog(tester);

    await tester.tap(find.bySemanticsIdentifier('test.similar.close'));
    await tester.pumpAndSettle();

    expect(choices.single, isNull);
  });

  testWidgets('nome longo não estoura o diálogo em 390 px', (tester) async {
    await openDialog(
      tester,
      surfaceSize: const Size(390, 844),
      typedName: 'aspirador de pó e água industrial com reservatório grande',
      options: const [
        CatalogMatch(
          id: 1,
          name: 'aspirador de pó e água industrial com reservatorio',
          deviceCount: 1200,
        ),
      ],
    );

    expect(tester.takeException(), isNull);
    final button = tester.getRect(
      find.bySemanticsIdentifier('test.similar.createAnyway'),
    );
    expect(button.left, greaterThanOrEqualTo(0));
    expect(button.right, lessThanOrEqualTo(390));
  });
}
