import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';

void main() {
  group('WsTheme.light', () {
    final theme = WsTheme.light();

    test('ancora o ColorScheme na cor primária da marca', () {
      expect(theme.colorScheme.primary, WsColors.primary);
      expect(theme.colorScheme.brightness, Brightness.light);
      expect(theme.colorScheme.surfaceTint, Colors.transparent);
    });

    test('usa o fundo de tela quase branco', () {
      expect(theme.scaffoldBackgroundColor, WsColors.surfaceSubtle);
    });

    test(
      'usa Inter como família padrão e preserva títulos em Plus Jakarta Sans',
      () {
        expect(theme.textTheme.bodyMedium?.fontFamily, WsFonts.inter);
        expect(
          theme.textTheme.bodyMedium?.fontSize,
          WsTextStyles.body.fontSize,
        );
        expect(theme.textTheme.bodyMedium?.color, WsColors.textPrimary);
        expect(theme.textTheme.headlineSmall?.fontFamily, WsFonts.headline);
        expect(theme.textTheme.titleLarge?.fontFamily, WsFonts.headline);
        expect(theme.textTheme.titleMedium?.fontFamily, WsFonts.headline);
        expect(theme.textTheme.bodySmall?.color, WsColors.textSecondary);
      },
    );

    test('diálogo branco com raio lg e borda de 1px', () {
      final dialog = theme.dialogTheme;
      expect(dialog.backgroundColor, WsColors.surface);
      expect(dialog.surfaceTintColor, Colors.transparent);
      expect(
        dialog.shape,
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(WsRadius.lg)),
          side: BorderSide(color: WsColors.border),
        ),
      );
      expect(dialog.elevation, 3);
    });

    test('ColorScheme alinhado ao DESIGN.md', () {
      final scheme = theme.colorScheme;
      expect(scheme.primary, WsColors.primary);
      expect(scheme.onPrimaryContainer, WsColors.primaryDeep);
      expect(scheme.onPrimaryContainer, const Color(0xFF1E3A8A));
      expect(scheme.secondary, WsColors.secondary);
      expect(scheme.secondary, const Color(0xFF4D5B94));
      expect(scheme.outline, WsColors.textMuted);
      expect(scheme.outlineVariant, WsColors.border);
      expect(scheme.surfaceContainerLow, WsColors.surfaceContainerLow);
      expect(scheme.surfaceContainer, WsColors.surfaceContainer);
      expect(scheme.surfaceContainerHigh, WsColors.surfaceContainerHigh);
      expect(scheme.surface, WsColors.surface);
    });

    test('card plano com borda', () {
      final card = theme.cardTheme;
      expect(card.elevation, 0);
      expect(
        card.shape,
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.md),
          side: const BorderSide(color: WsColors.border),
        ),
      );
    });

    test('botões com raio sm, padding 20×10 e sem elevação', () {
      const states = <WidgetState>{};
      for (final style in [
        theme.filledButtonTheme.style,
        theme.elevatedButtonTheme.style,
        theme.outlinedButtonTheme.style,
        theme.textButtonTheme.style,
      ]) {
        final shape = style?.shape?.resolve(states);
        expect(shape, isA<RoundedRectangleBorder>());
        expect(
          (shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(WsRadius.sm),
        );
      }
      expect(
        theme.filledButtonTheme.style?.backgroundColor?.resolve(states),
        WsColors.primary,
      );
      expect(
        theme.filledButtonTheme.style?.backgroundColor?.resolve({
          WidgetState.hovered,
        }),
        WsColors.primaryDark,
      );
      expect(
        theme.outlinedButtonTheme.style?.backgroundColor?.resolve(states),
        WsColors.surface,
      );
      expect(
        theme.outlinedButtonTheme.style?.backgroundColor?.resolve({
          WidgetState.hovered,
        }),
        WsColors.surfaceContainerLow,
      );
      expect(
        theme.outlinedButtonTheme.style?.side?.resolve(states)?.color,
        WsColors.border,
      );
      expect(
        theme.outlinedButtonTheme.style?.foregroundColor?.resolve(states),
        WsColors.textPrimary,
      );
      expect(
        theme.textButtonTheme.style?.foregroundColor?.resolve(states),
        WsColors.primary,
      );
      expect(
        theme.filledButtonTheme.style?.textStyle?.resolve(states)?.fontSize,
        WsTextStyles.bodyMd.fontSize,
      );
      expect(
        theme.filledButtonTheme.style?.textStyle?.resolve(states)?.fontWeight,
        FontWeight.w500,
      );
      expect(
        theme.filledButtonTheme.style?.padding?.resolve(states),
        const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      );
      expect(theme.filledButtonTheme.style?.iconSize?.resolve(states), 18);
      expect(theme.elevatedButtonTheme.style?.elevation?.resolve(states), 0);
    });

    test('inputDecorationTheme usa a decoração única dos campos', () {
      final input = theme.inputDecorationTheme;
      expect(input.filled, isTrue);
      expect(
        WidgetStateProperty.resolveAs(input.fillColor, {}),
        WsColors.surfaceContainerLow,
      );
      expect(
        WidgetStateProperty.resolveAs(input.fillColor, {WidgetState.focused}),
        WsColors.surface,
      );
      expect(input.contentPadding, WsFieldDecoration.contentPadding);
      final enabled = input.enabledBorder! as OutlineInputBorder;
      expect(enabled.borderSide.color, WsColors.border);
      expect(enabled.borderRadius, BorderRadius.circular(WsRadius.sm));
      final focused = input.focusedBorder! as OutlineInputBorder;
      expect(focused.borderSide.color, WsColors.primary);
      expect(input.errorStyle?.color, WsColors.danger);
      expect(input.errorStyle?.fontWeight, FontWeight.w400);
      expect(input.errorStyle?.fontSize, 12);
      expect(
        WidgetStateProperty.resolveAs(input.hintStyle!, {}).color,
        WsColors.textMuted,
      );
    });

    test('snackbarTheme: fundo escuro, texto claro, raio 8 e floating', () {
      final snack = theme.snackBarTheme;
      expect(snack.backgroundColor, WsColors.textPrimary);
      expect(snack.contentTextStyle?.color, WsColors.onPrimary);
      expect(snack.contentTextStyle?.fontSize, 14);
      expect(snack.behavior, SnackBarBehavior.floating);
      expect(
        (snack.shape! as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(WsRadius.sm),
      );
    });

    test('chips pastel em pílula', () {
      final chip = theme.chipTheme;
      expect(chip.backgroundColor, WsColors.primaryTint);
      expect(chip.side?.color, WsColors.primaryBorder);
      expect(chip.shape, isA<StadiumBorder>());
    });

    test('estados de interação usam tons da marca', () {
      expect(theme.hoverColor, WsColors.primaryTint);
      expect(theme.focusColor, WsColors.primaryTint);
      expect(theme.highlightColor, WsColors.primaryOverlay);
      expect(theme.splashColor, WsColors.primaryOverlay);
    });

    test('textTheme deriva dos papéis do WsTextStyles', () {
      final text = theme.textTheme;
      expect(text.headlineSmall?.fontSize, WsTextStyles.pageTitle.fontSize);
      expect(text.titleLarge?.fontSize, WsTextStyles.sectionTitle.fontSize);
      expect(text.bodyMedium?.fontSize, WsTextStyles.body.fontSize);
      expect(text.bodyMedium?.color, WsColors.textPrimary);
    });

    test('ws_theme_propagates_option_b_tokens', () {
      final text = theme.textTheme;

      expect(text.headlineSmall?.fontSize, 28);
      expect(text.headlineSmall?.fontWeight, FontWeight.w700);
      expect(text.titleLarge?.fontSize, 21);
      expect(text.titleLarge?.fontWeight, FontWeight.w700);
      expect(text.titleMedium?.fontSize, 17);
      expect(text.titleMedium?.fontWeight, FontWeight.w700);
      expect(text.titleSmall?.fontSize, 13.5);
      expect(text.titleSmall?.fontWeight, FontWeight.w600);
      expect(text.bodyLarge?.fontSize, 15);
      expect(text.bodyMedium?.fontSize, 15);
      expect(text.bodySmall?.fontSize, 13.5);
      expect(text.labelMedium?.fontSize, 13.5);
      expect(text.labelSmall?.fontSize, 12.5);

      expect(text.headlineSmall?.color, WsColors.textPrimary);
      expect(text.bodySmall?.color, WsColors.textSecondary);
      expect(theme.colorScheme.onSurface, WsColors.textPrimary);
      expect(theme.colorScheme.onSurfaceVariant, WsColors.textSecondary);
    });

    test('usa fade curto no desktop e mantém transições padrão no mobile', () {
      final builders = theme.pageTransitionsTheme.builders;
      final defaults = const PageTransitionsTheme().builders;
      const desktopPlatforms = {
        TargetPlatform.linux,
        TargetPlatform.windows,
        TargetPlatform.macOS,
      };

      for (final platform in desktopPlatforms) {
        final builder = builders[platform];
        expect(builder, isNotNull, reason: '$platform sem builder');
        expect(
          builder!.transitionDuration,
          const Duration(milliseconds: 140),
          reason: '$platform sem fade curto',
        );
        expect(
          builder.reverseTransitionDuration,
          const Duration(milliseconds: 110),
        );
      }

      for (final platform in defaults.keys) {
        if (desktopPlatforms.contains(platform)) continue;
        expect(
          builders[platform]?.runtimeType,
          defaults[platform]?.runtimeType,
          reason: '$platform não usa o builder padrão',
        );
      }
    });
  });

  group('WsTheme.light(disablePageTransitions: true)', () {
    final theme = WsTheme.light(disablePageTransitions: true);

    test('zera a duração da transição em todas as plataformas', () {
      for (final platform in TargetPlatform.values) {
        final builder = theme.pageTransitionsTheme.builders[platform];
        expect(builder, isNotNull, reason: '$platform sem builder');
        expect(
          builder!.transitionDuration,
          Duration.zero,
          reason: '$platform com animação',
        );
      }
    });

    testWidgets('devolve o child direto, sem wrapper de transição', (
      tester,
    ) async {
      final context = await _pumpContext(tester);
      final route = MaterialPageRoute<void>(builder: (_) => const SizedBox());
      const child = SizedBox(key: Key('page-content'));

      for (final platform in TargetPlatform.values) {
        final builder = theme.pageTransitionsTheme.builders[platform]!;
        expect(
          builder.buildTransitions(
            route,
            context,
            const AlwaysStoppedAnimation<double>(0.5),
            const AlwaysStoppedAnimation<double>(0.5),
            child,
          ),
          same(child),
          reason: '$platform envolve o child numa transição',
        );
      }
    });
  });
}

Future<BuildContext> _pumpContext(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (builderContext) {
          context = builderContext;
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return context;
}
