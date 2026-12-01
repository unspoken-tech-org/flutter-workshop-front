import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_dropdown_button_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

InputDecoration _decorationOf(WidgetTester tester) {
  return tester.widget<InputDecorator>(find.byType(InputDecorator)).decoration;
}

OutlineInputBorder _asBorder(InputBorder? border) {
  expect(border, isA<OutlineInputBorder>());
  return border! as OutlineInputBorder;
}

void main() {
  group('WsFieldDecoration', () {
    test('usa os tokens do Design System', () {
      final decoration = WsFieldDecoration.standard();

      expect(decoration.filled, isTrue);
      expect(decoration.fillColor, WsColors.surface);
      expect(decoration.contentPadding, WsFieldDecoration.contentPadding);
      expect(WsFieldDecoration.contentPadding, isA<EdgeInsets>());
      expect(
        WsFieldDecoration.contentPadding,
        const EdgeInsets.symmetric(
          horizontal: WsSpacing.md,
          vertical: WsSpacing.md,
        ),
      );

      final enabled = _asBorder(decoration.enabledBorder);
      expect(enabled.borderSide.color, WsColors.border);
      expect(enabled.borderRadius, BorderRadius.circular(WsRadius.sm));

      final focused = _asBorder(decoration.focusedBorder);
      expect(focused.borderSide.color, WsColors.primary);
      expect(focused.borderSide.width, 1.5);

      expect(decoration.errorStyle?.color, WsColors.error);
      expect(decoration.hintStyle?.color, WsColors.textSecondary);
      expect(decoration.labelStyle?.color, WsColors.textSecondary);
    });

    test('desabilitado usa o fundo suave e a borda padrão', () {
      final decoration = WsFieldDecoration.standard(enabled: false);

      expect(decoration.fillColor, WsColors.surfaceSubtle);
      expect(
        _asBorder(decoration.disabledBorder).borderSide.color,
        WsColors.border,
      );
    });
  });

  group('Campos usam a decoração do Design System', () {
    testWidgets('CustomTextField não redefine cor nem foco', (tester) async {
      await tester.pumpWidget(
        _wrap(const CustomTextField(headerLabel: 'Nome', hintText: 'Digite')),
      );

      final decoration = _decorationOf(tester);
      expect(
        _asBorder(decoration.enabledBorder).borderSide.color,
        WsColors.border,
      );
      expect(
        _asBorder(decoration.focusedBorder).borderSide.color,
        WsColors.primary,
      );
      expect(decoration.fillColor, WsColors.surface);
      expect(
        tester.widget<TextField>(find.byType(TextField)).style,
        WsFieldDecoration.valueStyle,
      );
    });

    testWidgets('CustomDropdownButtonFormField segue o mesmo padrão', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          CustomDropdownButtonFormField(
            headerLabel: 'Sexo',
            hintText: 'Selecione',
            items: const ['Feminino', 'Masculino'],
            onChanged: (_) {},
          ),
        ),
      );

      final decoration = _decorationOf(tester);
      expect(
        _asBorder(decoration.enabledBorder).borderSide.color,
        WsColors.border,
      );
      expect(
        _asBorder(decoration.focusedBorder).borderSide.color,
        WsColors.primary,
      );
      expect(decoration.fillColor, WsColors.surface);
      expect(
        tester
            .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
            .style,
        WsFieldDecoration.valueStyle,
      );
    });
  });
}
