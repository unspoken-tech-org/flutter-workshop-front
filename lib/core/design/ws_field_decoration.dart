import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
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
    horizontal: WsSpacing.md,
    vertical: WsSpacing.md,
  );

  /// Rótulo flutuante dentro da caixa (`labelText`).
  static final TextStyle labelStyle = WsTextStyles.fieldLabel.copyWith(
    color: WsColors.textSecondary,
  );

  /// Placeholder de campo vazio.
  static final TextStyle hintStyle = WsTextStyles.body.copyWith(
    color: WsColors.textSecondary,
  );

  /// Texto do valor digitado/selecionado e das opções de menu.
  static final TextStyle valueStyle = WsTextStyles.body.copyWith(
    color: WsColors.textPrimary,
  );

  /// Mensagem de erro abaixo do campo.
  static final TextStyle errorStyle = WsTextStyles.caption.copyWith(
    color: WsColors.error,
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
      fillColor: enabled ? WsColors.surface : WsColors.surfaceSubtle,
      isDense: true,
      contentPadding: contentPadding ?? WsFieldDecoration.contentPadding,
      labelText: labelText,
      labelStyle: labelStyle,
      hintText: hintText,
      hintStyle: hintStyle,
      errorText: errorText,
      errorStyle: errorStyle,
      errorMaxLines: errorMaxLines,
      prefixIcon: prefixIcon,
      prefixText: prefixText,
      suffixIcon: suffixIcon,
      border: border(WsColors.border),
      enabledBorder: border(enabledBorderColor ?? WsColors.border),
      focusedBorder: border(WsColors.primary, width: 1.5),
      disabledBorder: border(WsColors.border),
      errorBorder: border(WsColors.error),
      focusedErrorBorder: border(WsColors.error, width: 1.5),
    );
  }
}
