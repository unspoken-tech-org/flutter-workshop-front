import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/cpf_cnpj_formatter.dart';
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

Color? _resolve(Color? color, Set<WidgetState> states) =>
    WidgetStateProperty.resolveAs(color, states);

void main() {
  group('WsFieldDecoration', () {
    test('usa os tokens do Design System', () {
      final decoration = WsFieldDecoration.standard();

      expect(decoration.filled, isTrue);
      expect(_resolve(decoration.fillColor, {}), WsColors.surfaceContainerLow);
      expect(
        _resolve(decoration.fillColor, {WidgetState.focused}),
        WsColors.surface,
      );
      expect(decoration.contentPadding, WsFieldDecoration.contentPadding);
      expect(WsFieldDecoration.contentPadding, isA<EdgeInsets>());
      expect(
        WsFieldDecoration.contentPadding,
        const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      );

      final enabled = _asBorder(decoration.enabledBorder);
      expect(enabled.borderSide.color, WsColors.border);
      expect(enabled.borderRadius, BorderRadius.circular(WsRadius.sm));

      final focused = _asBorder(decoration.focusedBorder);
      expect(focused.borderSide.color, WsColors.primary);
      expect(focused.borderSide.width, 1.5);

      expect(decoration.errorStyle?.color, WsColors.danger);
      expect(decoration.errorStyle?.fontWeight, FontWeight.w400);
      expect(decoration.errorStyle?.fontSize, 12);
      expect(
        WidgetStateProperty.resolveAs(decoration.hintStyle!, {}).color,
        WsColors.textMuted,
      );
      expect(decoration.labelStyle?.color, WsColors.textSecondary);
      expect(decoration.labelStyle?.fontWeight, FontWeight.w500);
      expect(decoration.labelStyle?.fontSize, 13);
      expect(
        WidgetStateProperty.resolveAs(WsFieldDecoration.valueStyle, {}).color,
        WsColors.textPrimary,
      );
      expect(
        WidgetStateProperty.resolveAs(WsFieldDecoration.valueStyle, {
          WidgetState.disabled,
        }).color,
        WsColors.textMuted.withValues(alpha: 0.75),
      );
      expect(
        WidgetStateProperty.resolveAs(
          WsFieldDecoration.monoValueStyle,
          {},
        ).fontFamily,
        WsFonts.mono,
      );
    });

    test('desabilitado mantém o fundo suave e a borda padrão', () {
      final decoration = WsFieldDecoration.standard(enabled: false);

      expect(
        _resolve(decoration.fillColor, {WidgetState.disabled}),
        WsColors.surfaceContainerLow,
      );
      expect(
        _asBorder(decoration.disabledBorder).borderSide.color,
        WsColors.border,
      );
    });

    test('repassa helperText, helperStyle e helperMaxLines', () {
      final style = WsFieldDecoration.helperStyle.copyWith(fontSize: 11);
      final decoration = WsFieldDecoration.standard(
        helperText: 'Ajuda',
        helperStyle: style,
        helperMaxLines: 2,
      );

      expect(decoration.helperText, 'Ajuda');
      expect(decoration.helperStyle, style);
      expect(decoration.helperMaxLines, 2);
    });

    test('sem helperText não define helper nem reserva linhas', () {
      final decoration = WsFieldDecoration.standard();

      expect(decoration.helperText, isNull);
      expect(decoration.helperMaxLines, isNull);
      expect(decoration.helperStyle, isNull);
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
      expect(_resolve(decoration.fillColor, {}), WsColors.surfaceContainerLow);
      expect(
        _resolve(decoration.fillColor, {WidgetState.focused}),
        WsColors.surface,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField)).style,
        WsFieldDecoration.valueStyle,
      );
    });

    testWidgets('CustomTextField aplica mono em campo mascarado', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          CustomTextField(
            headerLabel: 'CPF/CNPJ',
            inputFormatters: [CpfCnpjFormatter()],
          ),
        ),
      );

      expect(
        tester.widget<TextField>(find.byType(TextField)).style,
        WsFieldDecoration.monoValueStyle,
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
      expect(_resolve(decoration.fillColor, {}), WsColors.surfaceContainerLow);
      expect(
        tester
            .widget<DropdownButton<String>>(find.byType(DropdownButton<String>))
            .style,
        WsFieldDecoration.valueTextStyle(),
      );
    });
  });
}
