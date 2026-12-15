import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_status_colors.dart';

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
    test('fixa os tons do DESIGN.md (Opção B)', () {
      expect(WsColors.textPrimary, const Color(0xFF161614));
      expect(WsColors.textSecondary, const Color(0xFF52524C));
      expect(WsColors.textMuted, const Color(0xFF6B6B63));
      expect(WsColors.surfaceSubtle, const Color(0xFFF6F6F3));
      expect(WsColors.surface, const Color(0xFFFFFFFF));
    });

    test('textPrimary e textSecondary atingem AAA no surface', () {
      const tons = {
        'textPrimary': WsColors.textPrimary,
        'textSecondary': WsColors.textSecondary,
      };

      for (final MapEntry(key: nome, value: cor) in tons.entries) {
        expect(
          _contrastRatio(cor, WsColors.surface),
          greaterThanOrEqualTo(7),
          reason: '$nome não atinge 7.0:1 sobre surface',
        );
      }
    });

    test('textPrimary e textSecondary atingem AAA no surfaceSubtle', () {
      const tons = {
        'textPrimary': WsColors.textPrimary,
        'textSecondary': WsColors.textSecondary,
      };

      for (final MapEntry(key: nome, value: cor) in tons.entries) {
        expect(
          _contrastRatio(cor, WsColors.surfaceSubtle),
          greaterThanOrEqualTo(7),
          reason: '$nome não atinge 7.0:1 sobre surfaceSubtle',
        );
      }
    });

    test('textMuted atinge AA (4,5:1) no surface e no surfaceSubtle', () {
      for (final (nome, fundo) in [
        ('surface', WsColors.surface),
        ('surfaceSubtle', WsColors.surfaceSubtle),
      ]) {
        expect(
          _contrastRatio(WsColors.textMuted, fundo),
          greaterThanOrEqualTo(4.5),
          reason: 'textMuted não atinge 4.5:1 sobre $nome',
        );
      }
    });
  });

  group('WsStatusColors', () {
    test('fixa a paleta de status do tailwind.config do Stitch', () {
      expect(WsStatusColors.novo.foreground, const Color(0xFF475569));
      expect(WsStatusColors.novo.background, const Color(0xFFF1F5F9));
      expect(WsStatusColors.emAndamento.foreground, WsColors.primary);
      expect(WsStatusColors.emAndamento.background, WsColors.primaryTint);
      expect(WsStatusColors.aguardando.foreground, const Color(0xFFA16207));
      expect(WsStatusColors.aguardando.background, const Color(0xFFFEFCE8));
      expect(WsStatusColors.aprovado.foreground, const Color(0xFF0E7490));
      expect(WsStatusColors.aprovado.background, const Color(0xFFECFEFF));
      expect(WsStatusColors.naoAprovado.foreground, const Color(0xFFC2410C));
      expect(WsStatusColors.naoAprovado.background, const Color(0xFFFFF7ED));
      expect(WsStatusColors.pronto.foreground, const Color(0xFF15803D));
      expect(WsStatusColors.pronto.background, const Color(0xFFF0FDF4));
      expect(WsStatusColors.entregue.foreground, const Color(0xFF4D7C0F));
      expect(WsStatusColors.entregue.background, const Color(0xFFF7FEE7));
      expect(WsStatusColors.descartado.foreground, const Color(0xFFBE185D));
      expect(WsStatusColors.descartado.background, const Color(0xFFFDF2F8));
    });
  });
}
