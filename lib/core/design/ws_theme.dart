import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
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
          onPrimaryContainer: WsColors.primaryDeep,
          secondary: WsColors.secondary,
          surface: WsColors.surface,
          onSurface: WsColors.textPrimary,
          onSurfaceVariant: WsColors.textSecondary,
          surfaceTint: Colors.transparent,
          surfaceContainerLowest: WsColors.surface,
          surfaceContainerLow: WsColors.surfaceContainerLow,
          surfaceContainer: WsColors.surfaceContainer,
          surfaceContainerHigh: WsColors.surfaceContainerHigh,
          surfaceContainerHighest: WsColors.surfaceContainerHigh,
          outline: WsColors.textMuted,
          outlineVariant: WsColors.border,
          error: WsColors.danger,
        );

    final textTheme = _textTheme();
    final primaryButtonStyle = _primaryButtonStyle();
    final outlinedButtonStyle = _outlinedButtonStyle();

    return ThemeData(
      useMaterial3: true,
      fontFamily: WsFonts.inter,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: WsColors.surfaceSubtle,
      pageTransitionsTheme: disablePageTransitions
          ? PageTransitionsTheme(builders: _noPageTransitions)
          : PageTransitionsTheme(builders: _defaultPageTransitions),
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
        elevation: 3,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(WsRadius.lg)),
          side: BorderSide(color: WsColors.border),
        ),
        titleTextStyle: WsTextStyles.headlineMd.copyWith(
          color: WsColors.textPrimary,
        ),
        contentTextStyle: _inter(
          WsTextStyles.bodyMd,
        ).copyWith(color: WsColors.textPrimary),
      ),
      cardTheme: const CardThemeData(
        color: WsColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(WsRadius.md)),
          side: BorderSide(color: WsColors.border),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: WsColors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: WsColors.primaryTint,
        selectedColor: WsColors.primaryTint,
        side: const BorderSide(color: WsColors.primaryBorder),
        shape: const StadiumBorder(),
        labelStyle: _inter(
          WsTextStyles.bodySm,
        ).copyWith(color: WsColors.primary),
        deleteIconColor: WsColors.primary,
        checkmarkColor: WsColors.primary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(WsColors.surface),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? WsColors.primary
              : WsColors.borderStrong,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        overlayColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.focused) ||
                  states.contains(WidgetState.pressed)
              ? WsColors.primaryOverlay
              : null,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: primaryButtonStyle),
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButtonStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(style: outlinedButtonStyle),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          shadowColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
            ),
          ),
          iconSize: const WidgetStatePropertyAll(18),
          textStyle: WidgetStatePropertyAll(
            _inter(WsTextStyles.bodyMd.copyWith(fontWeight: FontWeight.w500)),
          ),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return WsColors.textMuted;
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.focused)) {
              return WsColors.primaryDark;
            }
            return WsColors.primary;
          }),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return WsColors.primaryOverlay;
            }
            if (states.contains(WidgetState.hovered)) {
              return WsColors.primaryTint;
            }
            return null;
          }),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: WsColors.textPrimary,
        contentTextStyle: _inter(
          WsTextStyles.bodyMd,
        ).copyWith(color: WsColors.onPrimary),
        actionTextColor: WsColors.primaryBorder,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: WsColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(WsRadius.md)),
          side: BorderSide(color: WsColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: WsFieldDecoration.fillColor,
        isDense: true,
        contentPadding: WsFieldDecoration.contentPadding,
        labelStyle: WsFieldDecoration.labelStyle,
        floatingLabelStyle: WsFieldDecoration.floatingLabelStyle,
        hintStyle: WsFieldDecoration.hintStyle,
        errorStyle: WsFieldDecoration.errorStyle,
        counterStyle: WsFieldDecoration.counterStyle,
        border: WsFieldDecoration.border(WsColors.border),
        enabledBorder: WsFieldDecoration.border(WsColors.border),
        focusedBorder: WsFieldDecoration.border(WsColors.primary, width: 1.5),
        disabledBorder: WsFieldDecoration.border(WsColors.border),
        errorBorder: WsFieldDecoration.border(WsColors.danger),
        focusedErrorBorder: WsFieldDecoration.border(
          WsColors.danger,
          width: 1.5,
        ),
      ),
    );
  }

  /// Campos de texto com 44px de altura no celular (`< 800px`), contra os 40px
  /// do desktop. Fica no `builder` do `MaterialApp`, acima do `Navigator`,
  /// para valer também em diálogos e bottom sheets.
  static Widget mobileFieldDensity(BuildContext context, Widget child) {
    final theme = Theme.of(context);
    return Theme(
      data: MediaQuery.sizeOf(context).width < 800
          ? theme.copyWith(
              inputDecorationTheme: theme.inputDecorationTheme.copyWith(
                visualDensity: const VisualDensity(vertical: 1),
              ),
            )
          : theme,
      child: child,
    );
  }

  /// Primário (Filled/Elevated): `primary`, hover `primaryDark`, texto branco
  /// `bodyMd` w500, raio 8, padding 20×10, ícone 18, sem elevação.
  static ButtonStyle _primaryButtonStyle() {
    return ButtonStyle(
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
        ),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      ),
      iconSize: const WidgetStatePropertyAll(18),
      textStyle: WidgetStatePropertyAll(
        _inter(WsTextStyles.bodyMd.copyWith(fontWeight: FontWeight.w500)),
      ),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return WsColors.onPrimary.withValues(alpha: 0.85);
        }
        return WsColors.onPrimary;
      }),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return WsColors.primary.withValues(alpha: 0.5);
        }
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.focused)) {
          return WsColors.primaryDark;
        }
        return WsColors.primary;
      }),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.pressed)
            ? WsColors.primaryOverlay
            : null,
      ),
    );
  }

  /// Secundário: contorno 1px `border`, fundo `surface`, hover
  /// `surfaceContainerLow`, texto `textPrimary`, raio 8, padding 20×10.
  static ButtonStyle _outlinedButtonStyle() {
    return ButtonStyle(
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
        ),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      ),
      iconSize: const WidgetStatePropertyAll(18),
      textStyle: WidgetStatePropertyAll(
        _inter(WsTextStyles.bodyMd.copyWith(fontWeight: FontWeight.w500)),
      ),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return WsColors.textMuted;
        }
        return WsColors.textPrimary;
      }),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return WsColors.surface;
        }
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.pressed) ||
            states.contains(WidgetState.focused)) {
          return WsColors.surfaceContainerLow;
        }
        return WsColors.surface;
      }),
      side: WidgetStateProperty.resolveWith<BorderSide?>((states) {
        if (states.contains(WidgetState.focused)) {
          return const BorderSide(color: WsColors.primary);
        }
        return const BorderSide(color: WsColors.border);
      }),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.pressed)
            ? WsColors.primaryOverlay
            : null,
      ),
    );
  }

  /// Garante a família padrão (`Inter`) em estilos que o Material aplica via
  /// `DefaultTextStyle`/`ButtonStyle` sem herdar do `textTheme`.
  static TextStyle _inter(TextStyle style) {
    if (style.fontFamily != null) return style;
    return style.copyWith(fontFamily: WsFonts.inter);
  }

  static final Map<TargetPlatform, PageTransitionsBuilder>
  _defaultPageTransitions = {
    ...const PageTransitionsTheme().builders,
    TargetPlatform.linux: const _DesktopFadePageTransitionsBuilder(),
    TargetPlatform.windows: const _DesktopFadePageTransitionsBuilder(),
    TargetPlatform.macOS: const _DesktopFadePageTransitionsBuilder(),
  };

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

/// Fade curto e suave para desktop/web, substituindo o zoom padrão do
/// Material 3 (300ms) por uma troca rápida e limpa.
class _DesktopFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const _DesktopFadePageTransitionsBuilder();

  static final Animatable<double> _fadeTween = CurveTween(
    curve: Curves.easeOutCubic,
  );

  @override
  Duration get transitionDuration => const Duration(milliseconds: 140);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 110);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst) return child;
    return FadeTransition(opacity: animation.drive(_fadeTween), child: child);
  }
}
