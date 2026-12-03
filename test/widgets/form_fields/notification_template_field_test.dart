import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_placeholder.dart';
import 'package:flutter_workshop_front/widgets/form_fields/notification_template_field.dart';

void main() {
  testWidgets('destaca placeholders conhecidos e mantém o texto puro', (
    tester,
  ) async {
    final controller = NotificationTemplateController(
      text: 'Olá {cliente}, OS {os} {desconhecido}',
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotificationTemplateField(
            controller: controller,
            semanticsIdentifier: 'test.body',
            maxLength: 100,
          ),
        ),
      ),
    );

    final span = controller.buildTextSpan(
      context: tester.element(find.byType(NotificationTemplateField)),
      withComposing: false,
    );
    final badges = <String>[];
    span.visitChildren((child) {
      if (child is TextSpan && child.style?.backgroundColor != null) {
        badges.add(child.text!);
      }
      return true;
    });

    expect(badges, ['{cliente}', '{os}']);
    expect(span.toPlainText(), controller.text);
    expect(controller.text, contains('{desconhecido}'));
    expect(find.bySemanticsIdentifier('test.body'), findsOneWidget);
  });

  test('cada placeholder tem cor própria', () {
    final colors = NotificationPlaceholder.values
        .map((p) => notificationPlaceholderColors(p).$1)
        .toSet();
    expect(colors.length, NotificationPlaceholder.values.length);
  });
}
