import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Tema global do app (só claro; PLANO_DESIGN_SYSTEM, Etapa 1).
abstract final class WsTheme {
  /// [disablePageTransitions] aplica um [PageTransitionsBuilder] sem animação
  /// em todas as plataformas. Usado só nos runs de E2E web
  /// (`AppConfig.enableWebSemantics`, restrito ao debug): sem a transição, um
  /// clique logo após trocar de rota não cai no meio da animação e o campo de
  /// texto mantém o foco.
  static ThemeData light({bool disablePageTransitions = false}) {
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
    final buttonTextStyle = _inter(WsTextStyles.button);

    return ThemeData(
      useMaterial3: true,
      fontFamily: WsFonts.inter,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: WsColors.surfaceSubtle,
      pageTransitionsTheme: disablePageTransitions
          ? PageTransitionsTheme(builders: _noPageTransitions)
          : null,
      // Hover/foco/splash dos menus e controles em tons da marca: o padrão do
      // Material pinta cinza neutro (fora da matriz de cores do DS), visível
      // nos itens de dropdown e listas.
      hoverColor: WsColors.primaryTint,
      focusColor: WsColors.primaryTint,
      splashColor: WsColors.primaryOverlay,
      highlightColor: WsColors.primaryOverlay,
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
        contentTextStyle: _inter(
          WsTextStyles.body,
        ).copyWith(color: WsColors.textPrimary),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: WsColors.primaryTint,
        selectedColor: WsColors.primaryTint,
        side: const BorderSide(color: WsColors.primaryBorder),
        shape: const StadiumBorder(),
        labelStyle: _inter(
          WsTextStyles.bodySmall,
        ).copyWith(color: WsColors.primaryDark),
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
          elevation: 0,
          shape: pillShape,
          padding: buttonPadding,
          textStyle: buttonTextStyle,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shape: pillShape,
          padding: buttonPadding,
          textStyle: buttonTextStyle,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: WsColors.surface,
          shape: pillShape,
          padding: buttonPadding,
          textStyle: buttonTextStyle,
          side: const BorderSide(color: WsColors.border),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: pillShape,
          textStyle: buttonTextStyle,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: WsColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.md),
          side: const BorderSide(color: WsColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: WsColors.surface,
        isDense: true,
        contentPadding: WsFieldDecoration.contentPadding,
        labelStyle: WsFieldDecoration.labelStyle,
        hintStyle: WsFieldDecoration.hintStyle,
        errorStyle: WsFieldDecoration.errorStyle,
        border: WsFieldDecoration.border(WsColors.border),
        enabledBorder: WsFieldDecoration.border(WsColors.border),
        focusedBorder: WsFieldDecoration.border(WsColors.primary, width: 1.5),
        disabledBorder: WsFieldDecoration.border(WsColors.border),
        errorBorder: WsFieldDecoration.border(WsColors.error),
        focusedErrorBorder: WsFieldDecoration.border(
          WsColors.error,
          width: 1.5,
        ),
      ),
    );
  }

  /// Garante a família padrão (`Inter`) em estilos que o Material aplica via
  /// `DefaultTextStyle`/`ButtonStyle` sem herdar do `textTheme`.
  static TextStyle _inter(TextStyle style) {
    if (style.fontFamily != null) return style;
    return style.copyWith(fontFamily: WsFonts.inter);
  }

  static final Map<TargetPlatform, PageTransitionsBuilder> _noPageTransitions =
      {
        for (final platform in TargetPlatform.values)
          platform: const _NoPageTransitionsBuilder(),
      };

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

/// Devolve o [child] direto (sem wrapper) e zera a duração da rota, que o
/// Material lê do builder ([MaterialRouteTransitionMixin.transitionDuration]).
class _NoPageTransitionsBuilder extends PageTransitionsBuilder {
  const _NoPageTransitionsBuilder();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
