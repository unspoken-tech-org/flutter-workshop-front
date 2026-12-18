import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Decoração padrão dos campos de formulário do Design System.
///
/// Fonte única do visual de `InputDecoration` (fundo, bordas, padding, fonte
/// do valor e do erro). `WsTheme` monta o `inputDecorationTheme` a partir
/// destes mesmos valores e os widgets de campo (`CustomTextField`,
/// `CustomDateFormField`, `CustomDropdownButtonFormField`,
/// `SecondaryPhoneFormField` e `WsDropdownFormField`) param de repetir a
/// paleta antiga (cinza/azul literais), que divergia dos tokens.
abstract final class WsFieldDecoration {
  /// Padding interno padrão (mesmo do `inputDecorationTheme` do tema).
  static const EdgeInsetsGeometry contentPadding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 10,
  );

  /// Padding dos dropdowns: o `DropdownButton` denso tem 24px de conteúdo
  /// (contra 20px do texto), então 8px verticais mantêm os mesmos 40px de
  /// altura e o texto alinhado ao `CustomTextField` ao lado.
  static const EdgeInsetsGeometry dropdownContentPadding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 8,
  );

  /// Fundo preenchido: `surfaceContainerLow`; em foco vira `surface`.
  static final WidgetStateColor fillColor = WidgetStateColor.resolveWith((
    states,
  ) {
    if (states.contains(WidgetState.disabled)) {
      return WsColors.surfaceContainerLow;
    }
    if (states.contains(WidgetState.focused)) {
      return WsColors.surface;
    }
    return WsColors.surfaceContainerLow;
  });

  /// Rótulo flutuante dentro da caixa (`labelText`).
  static final TextStyle labelStyle = WsTextStyles.bodySm.copyWith(
    fontWeight: FontWeight.w500,
    color: WsColors.textSecondary,
  );

  /// Rótulo flutuante quando o campo está preenchido/focado.
  static final TextStyle floatingLabelStyle = WsTextStyles.bodySm.copyWith(
    fontWeight: FontWeight.w500,
    color: WsColors.textPrimary,
  );

  /// Placeholder de campo vazio.
  static final TextStyle hintStyle = WidgetStateTextStyle.resolveWith(
    (states) => WsTextStyles.bodyMd.copyWith(
      color: states.contains(WidgetState.disabled)
          ? WsColors.textMuted.withValues(alpha: 0.75)
          : WsColors.textMuted,
    ),
  );

  /// Placeholder de campo numérico com máscara (CPF/CNPJ, telefone, valor),
  /// em `JetBrains Mono` como no Stitch.
  static final TextStyle monoHintStyle = WidgetStateTextStyle.resolveWith(
    (states) => WsTextStyles.bodyMd.copyWith(
      fontFamily: WsFonts.mono,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: states.contains(WidgetState.disabled)
          ? WsColors.textMuted.withValues(alpha: 0.75)
          : WsColors.textMuted,
    ),
  );

  /// Texto do valor digitado/selecionado e das opções de menu.
  static final TextStyle valueStyle = WidgetStateTextStyle.resolveWith(
    (states) => WsTextStyles.bodyMd.copyWith(
      color: states.contains(WidgetState.disabled)
          ? WsColors.textMuted.withValues(alpha: 0.75)
          : WsColors.textPrimary,
    ),
  );

  /// Valor de campos numéricos (CPF/CNPJ, telefone, valores e datas) em
  /// `JetBrains Mono` com algarismos tabulares.
  static final TextStyle monoValueStyle = WidgetStateTextStyle.resolveWith(
    (states) => WsTextStyles.bodyMd.copyWith(
      fontFamily: WsFonts.mono,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: states.contains(WidgetState.disabled)
          ? WsColors.textMuted.withValues(alpha: 0.75)
          : WsColors.textPrimary,
    ),
  );

  /// Texto de campo desabilitado (sem estado de foco).
  static final TextStyle mutedValueStyle = WsTextStyles.bodyMd.copyWith(
    color: WsColors.textMuted.withValues(alpha: 0.75),
  );

  /// Placeholder resolvido para widgets que não recebem estados (`Text`).
  static final TextStyle hintTextStyle = WsTextStyles.bodyMd.copyWith(
    color: WsColors.textMuted,
  );

  /// Valor resolvido para widgets que não resolvem `WidgetStateTextStyle`
  /// (dropdowns, `Text`, etc.).
  static TextStyle valueTextStyle({bool enabled = true, bool mono = false}) {
    final color = enabled
        ? WsColors.textPrimary
        : WsColors.textMuted.withValues(alpha: 0.75);
    if (!mono) return WsTextStyles.bodyMd.copyWith(color: color);
    return WsTextStyles.bodyMd.copyWith(
      fontFamily: WsFonts.mono,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: color,
    );
  }

  /// Mensagem de erro abaixo do campo.
  static final TextStyle errorStyle = WsTextStyles.labelMd.copyWith(
    fontWeight: FontWeight.w400,
    color: WsColors.danger,
  );

  /// Texto auxiliar opcional abaixo do campo (mesmo espaço do erro).
  static final TextStyle helperStyle = WsTextStyles.labelMd.copyWith(
    fontWeight: FontWeight.w400,
    color: WsColors.textSecondary,
  );

  /// Contador de caracteres (`0/500`).
  static final TextStyle counterStyle = WsTextStyles.monoSm.copyWith(
    fontWeight: FontWeight.w400,
    color: WsColors.textMuted,
  );

  /// Borda de campo com o raio padrão do Design System.
  static OutlineInputBorder border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(WsRadius.sm),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  /// Decoração completa de um campo de formulário.
  ///
  /// [enabledBorderColor] permite destacar o campo com valor escolhido
  /// (ex.: comboboxes de catálogo) sem sair dos tokens.
  static InputDecoration standard({
    String? labelText,
    String? hintText,
    String? errorText,
    String? helperText,
    TextStyle? helperStyle,
    int? helperMaxLines,
    bool enabled = true,
    Color? enabledBorderColor,
    EdgeInsetsGeometry? contentPadding,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? prefixText,
    int errorMaxLines = 1,
  }) {
    return InputDecoration(
      filled: true,
      fillColor: fillColor,
      isDense: true,
      contentPadding: contentPadding ?? WsFieldDecoration.contentPadding,
      labelText: labelText,
      labelStyle: labelStyle,
      floatingLabelStyle: floatingLabelStyle,
      hintText: hintText,
      hintStyle: hintStyle,
      errorText: errorText,
      errorStyle: errorStyle,
      errorMaxLines: errorMaxLines,
      helperText: helperText,
      helperStyle: helperText == null
          ? null
          : (helperStyle ?? WsFieldDecoration.helperStyle),
      helperMaxLines: helperText == null ? null : (helperMaxLines ?? 2),
      counterStyle: counterStyle,
      prefixIcon: prefixIcon,
      prefixText: prefixText,
      suffixIcon: suffixIcon,
      border: border(WsColors.border),
      enabledBorder: border(enabledBorderColor ?? WsColors.border),
      focusedBorder: border(WsColors.primary, width: 1.5),
      disabledBorder: border(WsColors.border),
      errorBorder: border(WsColors.danger),
      focusedErrorBorder: border(WsColors.danger, width: 1.5),
    );
  }
}
