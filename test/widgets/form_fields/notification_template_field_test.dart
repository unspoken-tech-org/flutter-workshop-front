import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_placeholder.dart';
import 'package:flutter_workshop_front/widgets/form_fields/notification_template_field.dart';

import '../../support/widget_test_harness.dart';

void main() {
  Future<void> pumpField(
    WidgetTester tester,
    NotificationTemplateController controller, {
    ValueChanged<String>? onChanged,
    int maxLength = 500,
  }) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 800));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotificationTemplateField(
            controller: controller,
            semanticsIdentifier: 'test.body',
            maxLength: maxLength,
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }

  Finder editableFinder() => find.descendant(
    of: find.bySemanticsIdentifier('test.body'),
    matching: find.byType(EditableText),
  );

  Future<void> focusAt(
    WidgetTester tester,
    NotificationTemplateController controller,
    int templateOffset,
  ) async {
    await tester.showKeyboard(editableFinder());
    controller.templateSelection = TextSelection.collapsed(
      offset: templateOffset,
    );
    await tester.pump();
  }

  group('renderização', () {
    testWidgets('desenha cada placeholder conhecido como WidgetSpan', (
      tester,
    ) async {
      final controller = NotificationTemplateController(
        text: 'Olá {cliente}, OS {os} {desconhecido}',
      );
      addTearDown(controller.dispose);
      await pumpField(tester, controller);

      final span = controller.buildTextSpan(
        context: tester.element(find.byType(NotificationTemplateField)),
        withComposing: false,
      );
      final chips = <NotificationPlaceholder>[];
      span.visitChildren((child) {
        if (child is WidgetSpan) {
          chips.add((child.child as NotificationPlaceholderChip).placeholder);
        }
        return true;
      });

      expect(chips, [
        NotificationPlaceholder.customer,
        NotificationPlaceholder.order,
      ]);
      // O texto desenhado tem 1 caractere por chip: bate 1:1 com o editor.
      expect(span.toPlainText(), controller.text);
      expect(controller.templateText, 'Olá {cliente}, OS {os} {desconhecido}');
      expect(find.byType(NotificationPlaceholderChip), findsNWidgets(2));
    });

    testWidgets('chip usa cores e cantos do design system', (tester) async {
      final controller = NotificationTemplateController(text: '{cliente}');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);

      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(NotificationPlaceholderChip),
          matching: find.byType(Container),
        ),
      );
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.color, WsColors.primaryTint);
      expect(decoration.borderRadius, isNotNull);
      expect(container.padding, isNotNull);
      final label = tester.widget<Text>(
        find.descendant(
          of: find.byType(NotificationPlaceholderChip),
          matching: find.text('cliente'),
        ),
      );
      expect(label.style!.color, WsColors.primary);
    });

    test('o editor não usa cores fixas nem chaves escondidas', () {
      final source = File(
        'lib/widgets/form_fields/notification_template_field.dart',
      ).readAsStringSync();
      expect(source, isNot(contains('Color(0x')));
      expect(source, isNot(contains('fontSize: 0.')));
    });

    test('placeholders são coloridos por tipo, com tons soft do DS', () {
      final background = {
        for (final p in NotificationPlaceholder.values)
          p.key: notificationPlaceholderColors(p).$1,
      };
      expect(background['cliente'], WsColors.primaryTint);
      expect(background['os'], WsColors.violetTint);
      expect(background['aparelho'], WsColors.infoTint);
      expect(background['acessorios'], WsColors.infoTint);
      expect(background['valor'], WsColors.successTint);
      expect(background['saldo'], WsColors.successTint);
      expect(background['defeito'], WsColors.warningTint);
      expect(background['laudo'], WsColors.warningTint);
      expect(background.length, NotificationPlaceholder.values.length);
    });
  });

  group('× dentro do chip (contrato E2E)', () {
    Rect chipRect(WidgetTester tester, int index) =>
        tester.getRect(find.byType(NotificationPlaceholderChip).at(index));

    testWidgets('tocar no × do 2º chip remove só ele', (tester) async {
      final controller = NotificationTemplateController(
        text: 'Olá {cliente}, OS {os} e {aparelho}',
      );
      addTearDown(controller.dispose);
      String? changed;
      await pumpField(tester, controller, onChanged: (v) => changed = v);
      await tester.pump();

      final chip = chipRect(tester, 1);
      await tester.tapAt(Offset(chip.right - 6, chip.center.dy));
      await tester.pump();

      expect(controller.templateText, 'Olá {cliente}, OS  e {aparelho}');
      expect(changed, 'Olá {cliente}, OS  e {aparelho}');
      expect(controller.chips, [
        NotificationPlaceholder.customer,
        NotificationPlaceholder.device,
      ]);
    });

    testWidgets('tocar no texto posiciona o cursor sem remover nada', (
      tester,
    ) async {
      final controller = NotificationTemplateController(
        text: 'Olá mundo {cliente} fim',
      );
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await tester.pump();

      final chip = chipRect(tester, 0);
      // Bem à esquerda do chip, sobre "Olá mundo".
      await tester.tapAt(Offset(chip.left - 30, chip.center.dy));
      await tester.pumpAndSettle();

      expect(controller.templateText, 'Olá mundo {cliente} fim');
      expect(controller.selection.isValid, isTrue);
      expect(controller.selection.isCollapsed, isTrue);
      expect(controller.selection.baseOffset, lessThan(10));
    });

    testWidgets('tocar no chip fora do × não remove', (tester) async {
      final controller = NotificationTemplateController(
        text: 'Olá {cliente} fim',
      );
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await tester.pump();

      final chip = chipRect(tester, 0);
      await tester.tapAt(Offset(chip.left + 4, chip.center.dy));
      await tester.pumpAndSettle();

      expect(controller.templateText, 'Olá {cliente} fim');
      expect(controller.chips, [NotificationPlaceholder.customer]);
    });

    testWidgets('cada chip tem Semantics <campo>.chip.<i>.<key> que remove', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final controller = NotificationTemplateController(
        text: 'Olá {cliente}, OS {os}, {cliente}',
      );
      addTearDown(controller.dispose);
      String? changed;
      await pumpField(tester, controller, onChanged: (v) => changed = v);
      await tester.pump();

      for (final id in [
        'test.body.chip.0.cliente',
        'test.body.chip.1.os',
        'test.body.chip.2.cliente',
      ]) {
        expect(find.bySemanticsIdentifier(id), findsOneWidget, reason: id);
      }
      expect(
        tester.getSemantics(find.bySemanticsIdentifier('test.body.chip.1.os')),
        isSemantics(
          label: 'Remover ${NotificationPlaceholder.order.label}',
          isButton: true,
          hasTapAction: true,
        ),
      );

      tester.semantics.tap(
        find.semantics.byPredicate(
          (node) => node.identifier == 'test.body.chip.1.os',
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(controller.templateText, 'Olá {cliente}, OS , {cliente}');
      expect(changed, 'Olá {cliente}, OS , {cliente}');
      expect(find.bySemanticsIdentifier('test.body.chip.1.cliente'), findsOne);
      expect(
        find.bySemanticsIdentifier('test.body.chip.2.cliente'),
        findsNothing,
      );
      semantics.dispose();
    });

    testWidgets('não há mais lista badge.* e o contador continua', (
      tester,
    ) async {
      final controller = NotificationTemplateController(
        text: 'Olá {cliente}, OS {os}',
      );
      addTearDown(controller.dispose);
      await pumpField(tester, controller, maxLength: 100);
      await tester.pump();

      for (final id in ['test.body.badge.0.cliente', 'test.body.badge.1.os']) {
        expect(find.bySemanticsIdentifier(id), findsNothing, reason: id);
      }
      expect(find.byIcon(Icons.close), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(NotificationPlaceholderChip),
          matching: find.byIcon(Icons.close),
        ),
        findsNWidgets(2),
      );
      expect(find.text('22/100'), findsOneWidget);
    });
  });

  group('edição atômica dos chips', () {
    testWidgets('backspace logo após o chip remove o chip inteiro', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'Olá {cliente}!');
      addTearDown(controller.dispose);
      String? latestChanged;
      await pumpField(tester, controller, onChanged: (v) => latestChanged = v);
      await focusAt(tester, controller, 13);

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      expect(controller.templateText, 'Olá !');
      expect(
        controller.templateSelection,
        const TextSelection.collapsed(offset: 4),
      );
      expect(latestChanged, 'Olá !');
    });

    testWidgets('delete no início do chip também remove o chip inteiro', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'A {os} B');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await focusAt(tester, controller, 2);

      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pump();

      expect(controller.templateText, 'A  B');
    });

    testWidgets('`{os}}` cursor 4 + backspace remove o chip e resta `}`', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: '{os}}');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await focusAt(tester, controller, 4);

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      expect(controller.templateText, '}');
    });

    testWidgets('chips repetidos: backspace apaga o chip à esquerda', (
      tester,
    ) async {
      // Um diff por prefixo/sufixo apagaria o segundo chip.
      final controller = NotificationTemplateController(text: '{os}{cliente}');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await focusAt(tester, controller, 4);

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      expect(controller.templateText, '{cliente}');
      expect(
        controller.templateSelection,
        const TextSelection.collapsed(offset: 0),
      );
    });

    testWidgets('chips repetidos: delete apaga o chip à direita', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: '{os}{cliente}');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await focusAt(tester, controller, 0);

      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pump();

      expect(controller.templateText, '{cliente}');
    });

    testWidgets('digitar sobre a seleção de um chip o substitui', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'A {cliente} B');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await tester.showKeyboard(editableFinder());
      controller.templateSelection = const TextSelection(
        baseOffset: 2,
        extentOffset: 11,
      );
      await tester.pump();

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'A x B',
          selection: TextSelection.collapsed(offset: 3),
        ),
      );
      await tester.pump();

      expect(controller.templateText, 'A x B');
    });

    testWidgets('digitar `{os}` vira chip e o cursor fica após ele', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'A ');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await focusAt(tester, controller, 2);

      for (final char in ['{', 'o', 's', '}']) {
        final v = controller.value;
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: v.text + char,
            selection: TextSelection.collapsed(offset: v.text.length + 1),
          ),
        );
        await tester.pump();
      }

      expect(controller.templateText, 'A {os}');
      expect(controller.chips, [NotificationPlaceholder.order]);
      expect(
        controller.templateSelection,
        const TextSelection.collapsed(offset: 6),
      );
    });

    testWidgets('composição do IME é preservada ao digitar perto de chips', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: '{os} ');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await focusAt(tester, controller, 5);

      final v = controller.value;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: '${v.text}ã',
          selection: TextSelection.collapsed(offset: v.text.length + 1),
          composing: TextRange(start: v.text.length, end: v.text.length + 1),
        ),
      );
      await tester.pump();

      expect(controller.templateText, '{os} ã');
      expect(controller.value.composing, const TextRange(start: 2, end: 3));
    });

    testWidgets('o limite conta a string salva, não o texto exibido', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: '{cliente}');
      addTearDown(controller.dispose);
      await pumpField(tester, controller, maxLength: 10);
      await focusAt(tester, controller, 9);

      tester.testTextInput.enterText('${controller.text}ab');
      await tester.pump();

      expect(controller.templateText, '{cliente}');
      expect(find.text('9/10'), findsOneWidget);
    });
  });

  group('cursor e seleção', () {
    testWidgets('o cursor nunca fica dentro do chip', (tester) async {
      final controller = NotificationTemplateController(text: 'A {cliente} B');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);

      // Offsets da string pura dentro do placeholder vão para o fim do chip.
      controller.templateSelection = const TextSelection.collapsed(offset: 6);
      expect(
        controller.templateSelection,
        const TextSelection.collapsed(offset: 11),
      );
      // No texto exibido o chip é um caractere só: não há "dentro".
      expect(controller.text.length, 'A  B'.length + 1);
    });

    testWidgets('setas atravessam o chip de uma vez', (tester) async {
      final controller = NotificationTemplateController(text: 'A {cliente} B');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await focusAt(tester, controller, 2);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(
        controller.templateSelection,
        const TextSelection.collapsed(offset: 11),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(
        controller.templateSelection,
        const TextSelection.collapsed(offset: 2),
      );
    });

    testWidgets('`ab{os}` seleção [0,6] + Shift+← encolhe para [0,2]', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'ab{os}');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await tester.showKeyboard(editableFinder());
      controller.templateSelection = const TextSelection(
        baseOffset: 0,
        extentOffset: 6,
      );
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();

      expect(
        controller.templateSelection,
        const TextSelection(baseOffset: 0, extentOffset: 2),
      );
    });
  });

  group('round-trip', () {
    for (final body in [
      'Só texto, sem variáveis.',
      'Olá {cliente}, a OS #{os} do {aparelho} vale {valor} (saldo {saldo}).',
      '{os}{os}{cliente}',
      'Token {foo} desconhecido e {CLIENTE} maiúsculo',
      'Chaves soltas { } {{os}} {os {cliente}} }{',
      '',
    ]) {
      testWidgets('carregar e salvar devolve a mesma string: "$body"', (
        tester,
      ) async {
        final controller = NotificationTemplateController(text: body);
        addTearDown(controller.dispose);
        await pumpField(tester, controller);

        expect(controller.templateText, body);
        expect(find.text('${body.length}/500'), findsOneWidget);

        controller.setPlainText(body);
        expect(controller.templateText, body);
      });
    }

    testWidgets('carregar mantém a seleção inválida até o foco', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'Olá {cliente}');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      expect(controller.selection, const TextSelection.collapsed(offset: -1));
    });

    testWidgets('troca programática por `text =` trata a string como pura', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'Olá {cliente}!');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);

      controller.text = 'Olá {aparelho}!';

      expect(controller.templateText, 'Olá {aparelho}!');
      expect(controller.chips, [NotificationPlaceholder.device]);
    });

    testWidgets('editar e desfazer devolve exatamente o texto carregado', (
      tester,
    ) async {
      const body = 'Olá {cliente}, a OS #{os} do {aparelho} está pronta.';
      final controller = NotificationTemplateController(text: body);
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await focusAt(tester, controller, body.length);

      final v = controller.value;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: '${v.text} ',
          selection: TextSelection.collapsed(offset: v.text.length + 1),
        ),
      );
      await tester.pump();
      expect(controller.templateText, '$body ');

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.templateText, body);
    });
  });
}
