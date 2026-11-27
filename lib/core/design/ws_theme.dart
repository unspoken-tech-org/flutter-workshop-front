import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Tema global do app (só claro; PLANO_DESIGN_SYSTEM, Etapa 1).
abstract final class WsTheme {
  static ThemeData light() {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: WsColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: WsColors.primary,
          onPrimary: WsColors.onPrimary,
          primaryContainer: WsColors.primaryTint,
          onPrimaryContainer: WsColors.primaryDark,
          surface: WsColors.surface,
          onSurface: WsColors.textPrimary,
          onSurfaceVariant: WsColors.textSecondary,
          surfaceTint: Colors.transparent,
          surfaceContainerLowest: WsColors.surface,
          surfaceContainerLow: WsColors.surface,
          surfaceContainer: WsColors.surface,
          surfaceContainerHigh: WsColors.surfaceSubtle,
          surfaceContainerHighest: WsColors.surfaceSubtle,
          outline: WsColors.textSecondary,
          outlineVariant: WsColors.border,
          error: WsColors.danger,
        );

    final textTheme = _textTheme();
    const pillShape = StadiumBorder();
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: WsSpacing.lg,
      vertical: WsSpacing.md,
    );

    OutlineInputBorder inputBorder(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(WsRadius.sm),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: WsColors.surfaceSubtle,
      textTheme: textTheme,
      dividerTheme: const DividerThemeData(
        color: WsColors.border,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: WsColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.lg),
        ),
        titleTextStyle: WsTextStyles.sectionTitle.copyWith(
          color: WsColors.textPrimary,
        ),
        contentTextStyle: WsTextStyles.body.copyWith(
          color: WsColors.textPrimary,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: WsColors.primaryTint,
        selectedColor: WsColors.primaryTint,
        side: const BorderSide(color: WsColors.primaryBorder),
        shape: const StadiumBorder(),
        labelStyle: WsTextStyles.bodySmall.copyWith(
          color: WsColors.primaryDark,
        ),
        deleteIconColor: WsColors.primaryDark,
        checkmarkColor: WsColors.primaryDark,
      ),
      cardTheme: CardThemeData(
        color: WsColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.md),
          side: const BorderSide(color: WsColors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: pillShape,
          padding: buttonPadding,
          textStyle: WsTextStyles.button,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: pillShape,
          padding: buttonPadding,
          textStyle: WsTextStyles.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: pillShape,
          padding: buttonPadding,
          textStyle: WsTextStyles.button,
          side: const BorderSide(color: WsColors.border),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: pillShape,
          textStyle: WsTextStyles.button,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: WsColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: WsSpacing.md,
          vertical: WsSpacing.md,
        ),
        labelStyle: WsTextStyles.fieldLabel.copyWith(
          color: WsColors.textSecondary,
        ),
        hintStyle: WsTextStyles.body.copyWith(color: WsColors.textSecondary),
        border: inputBorder(WsColors.border),
        enabledBorder: inputBorder(WsColors.border),
        focusedBorder: inputBorder(WsColors.primary, width: 1.5),
        errorBorder: inputBorder(WsColors.danger),
        focusedErrorBorder: inputBorder(WsColors.danger, width: 1.5),
      ),
    );
  }

  static TextTheme _textTheme() {
    const color = WsColors.textPrimary;
    return TextTheme(
      headlineSmall: WsTextStyles.pageTitle.copyWith(color: color),
      titleLarge: WsTextStyles.sectionTitle.copyWith(color: color),
      titleMedium: WsTextStyles.cardTitle.copyWith(color: color),
      titleSmall: WsTextStyles.fieldLabel.copyWith(color: color),
      bodyLarge: WsTextStyles.body.copyWith(color: color),
      bodyMedium: WsTextStyles.body.copyWith(color: color),
      bodySmall: WsTextStyles.caption.copyWith(color: WsColors.textSecondary),
      labelLarge: WsTextStyles.button.copyWith(color: color),
      labelMedium: WsTextStyles.fieldLabel.copyWith(color: color),
      labelSmall: WsTextStyles.badge.copyWith(color: color),
    );
  }
}
