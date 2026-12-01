import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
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

    test('diálogo branco com raio lg', () {
      final dialog = theme.dialogTheme;
      expect(dialog.backgroundColor, WsColors.surface);
      expect(
        dialog.shape,
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.lg),
        ),
      );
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

    test('botões em formato pílula', () {
      const states = <WidgetState>{};
      for (final style in [
        theme.filledButtonTheme.style,
        theme.elevatedButtonTheme.style,
        theme.outlinedButtonTheme.style,
        theme.textButtonTheme.style,
      ]) {
        expect(style?.shape?.resolve(states), isA<StadiumBorder>());
      }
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
  });
}
