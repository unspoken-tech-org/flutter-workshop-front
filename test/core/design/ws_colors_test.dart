import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';

/// Razão de contraste WCAG 2.x entre duas cores opacas (1.0 a 21.0).
double _contrastRatio(Color foreground, Color background) {
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  final lighter = math.max(a, b);
  final darker = math.min(a, b);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('ws_colors_option_b_contrast', () {
    test('fixa os tons da Opção B (alta legibilidade)', () {
      expect(WsColors.textPrimary, const Color(0xFF0B1220));
      expect(WsColors.textSecondary, const Color(0xFF374151));
      expect(WsColors.textMuted, const Color(0xFF4B5563));
    });

    test('textPrimary, textSecondary e textMuted atingem AAA no surface', () {
      const tons = {
        'textPrimary': WsColors.textPrimary,
        'textSecondary': WsColors.textSecondary,
        'textMuted': WsColors.textMuted,
      };

      for (final MapEntry(key: nome, value: cor) in tons.entries) {
        expect(
          _contrastRatio(cor, WsColors.surface),
          greaterThanOrEqualTo(7),
          reason: '$nome não atinge 7.0:1 sobre surface',
        );
      }
    });

    test(
      'textPrimary, textSecondary e textMuted atingem AAA no surfaceSubtle',
      () {
        const tons = {
          'textPrimary': WsColors.textPrimary,
          'textSecondary': WsColors.textSecondary,
          'textMuted': WsColors.textMuted,
        };

        for (final MapEntry(key: nome, value: cor) in tons.entries) {
          expect(
            _contrastRatio(cor, WsColors.surfaceSubtle),
            greaterThanOrEqualTo(7),
            reason: '$nome não atinge 7.0:1 sobre surfaceSubtle',
          );
        }
      },
    );
  });
}
