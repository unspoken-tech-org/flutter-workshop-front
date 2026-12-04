import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_placeholder.dart';
import 'package:flutter_workshop_front/widgets/form_fields/notification_template_field.dart';

import '../../support/widget_test_harness.dart';

void main() {
  Future<void> pumpField(
    WidgetTester tester,
    NotificationTemplateController controller, {
    ValueChanged<String>? onChanged,
  }) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 800));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotificationTemplateField(
            controller: controller,
            semanticsIdentifier: 'test.body',
            maxLength: 500,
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

  group('renderização', () {
    testWidgets('desenha cada placeholder conhecido como chip inline', (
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
      final chips = <String>[];
      span.visitChildren((child) {
        if (child is TextSpan && child.style?.backgroundColor != null) {
          chips.add(child.text!);
        }
        return true;
      });

      expect(chips, ['cliente', 'os']);
      expect(span.toPlainText(), controller.text);
      expect(controller.text, contains('{desconhecido}'));
    });

    testWidgets('carregar um template mantém a string pura intacta', (
      tester,
    ) async {
      const body =
          'Olá {cliente}, seu {aparelho} (OS #{os}) está pronto. '
          'Valor: {valor}.';
      final controller = NotificationTemplateController(text: body);
      addTearDown(controller.dispose);
      await pumpField(tester, controller);

      expect(controller.text, body);
      expect(controller.selection, const TextSelection.collapsed(offset: -1));
    });
  });

  group('edição atômica dos chips', () {
    testWidgets('backspace logo após o chip remove o chip inteiro', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'Olá {cliente}!');
      addTearDown(controller.dispose);
      String? latestChanged;
      await pumpField(
        tester,
        controller,
        onChanged: (value) {
          latestChanged = value;
        },
      );

      await tester.showKeyboard(editableFinder());
      controller.selection = const TextSelection.collapsed(offset: 13);
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      expect(controller.text, 'Olá !');
      expect(controller.selection, const TextSelection.collapsed(offset: 4));
      expect(latestChanged, 'Olá !');
    });

    testWidgets('delete no início do chip também remove o chip inteiro', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'A {os} B');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);

      await tester.showKeyboard(editableFinder());
      // Cursor imediatamente antes de `{os}` e Delete para a direita.
      controller.selection = const TextSelection.collapsed(offset: 2);
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pump();

      expect(controller.text, 'A  B');
    });

    testWidgets('digitar sobre parte do chip substitui o chip inteiro', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'A {cliente} B');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await tester.showKeyboard(editableFinder());

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'A {client B',
          selection: TextSelection.collapsed(offset: 11),
        ),
      );
      await tester.pump();

      expect(controller.text, 'A  B');
      expect(controller.selection, const TextSelection.collapsed(offset: 2));
    });

    testWidgets('digitação livre ao redor dos chips preserva os chips', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'A {cliente} B');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);
      await tester.showKeyboard(editableFinder());

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'A oi {cliente} B',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );
      await tester.pump();
      expect(controller.text, 'A oi {cliente} B');

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'A oi {cliente} B!',
          selection: TextSelection.collapsed(offset: 17),
        ),
      );
      await tester.pump();
      expect(controller.text, 'A oi {cliente} B!');
    });
  });

  group('cursor e seleção', () {
    testWidgets('o cursor não fica dentro do chip', (tester) async {
      const body = 'A {cliente} B';
      final controller = NotificationTemplateController(text: body);
      addTearDown(controller.dispose);
      await pumpField(tester, controller);

      controller.value = const TextEditingValue(
        text: body,
        selection: TextSelection.collapsed(offset: 6),
      );
      // Sem direção anterior conhecida, encosta na borda mais próxima.
      expect(controller.selection, const TextSelection.collapsed(offset: 2));

      // Seta para a direita a partir do início do chip pula para o fim.
      controller.value = const TextEditingValue(
        text: body,
        selection: TextSelection.collapsed(offset: 3),
      );
      expect(controller.selection, const TextSelection.collapsed(offset: 11));

      // Seta para a esquerda a partir do fim volta para o início.
      controller.value = const TextEditingValue(
        text: body,
        selection: TextSelection.collapsed(offset: 10),
      );
      expect(controller.selection, const TextSelection.collapsed(offset: 2));
    });

    testWidgets('seleção parcial cresce até cobrir o chip inteiro', (
      tester,
    ) async {
      const body = 'A {cliente} B';
      final controller = NotificationTemplateController(text: body);
      addTearDown(controller.dispose);
      await pumpField(tester, controller);

      controller.value = const TextEditingValue(
        text: body,
        selection: TextSelection(baseOffset: 4, extentOffset: 7),
      );

      expect(
        controller.selection,
        const TextSelection(baseOffset: 2, extentOffset: 11),
      );
    });
  });

  group('round-trip', () {
    testWidgets('troca programática do texto preserva as chaves dos chips', (
      tester,
    ) async {
      final controller = NotificationTemplateController(text: 'Olá {cliente}!');
      addTearDown(controller.dispose);
      await pumpField(tester, controller);

      controller.text = 'Olá {aparelho}!';

      expect(controller.text, 'Olá {aparelho}!');
    });

    testWidgets('texto carregado é o mesmo serializado após edições', (
      tester,
    ) async {
      const body = 'Olá {cliente}, a OS #{os} do {aparelho} está pronta.';
      final controller = NotificationTemplateController(text: body);
      addTearDown(controller.dispose);
      await pumpField(tester, controller);

      await tester.showKeyboard(editableFinder());
      controller.selection = const TextSelection.collapsed(offset: body.length);
      await tester.pump();

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '$body ',
          selection: TextSelection.collapsed(offset: body.length + 1),
        ),
      );
      await tester.pump();
      expect(controller.text, '$body ');

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      expect(controller.text, body);
      final span = controller.buildTextSpan(
        context: tester.element(find.byType(NotificationTemplateField)),
        withComposing: false,
      );
      expect(span.toPlainText(), body);
    });
  });

  test('cada placeholder tem cor própria', () {
    final colors = NotificationPlaceholder.values
        .map((p) => notificationPlaceholderColors(p).$1)
        .toSet();
    expect(colors.length, NotificationPlaceholder.values.length);
  });
}
