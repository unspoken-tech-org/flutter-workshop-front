import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:yaml/yaml.dart';

/// Lê os blocos ```yaml do DESIGN.md oficial do Stitch na raiz do repo.
Map<String, dynamic> _loadDesignMdTokens() {
  final file = File('DESIGN.md');
  if (!file.existsSync()) {
    throw StateError('DESIGN.md deve ficar na raiz de flutter-workshop-front.');
  }
  final content = file.readAsStringSync();
  final blocks = RegExp(
    r'```yaml\s*\n(.*?)```',
    dotAll: true,
  ).allMatches(content).map((match) => match.group(1)!);

  final tokens = <String, dynamic>{};
  for (final block in blocks) {
    final parsed = loadYaml(block);
    if (parsed is YamlMap) {
      for (final entry in parsed.entries) {
        tokens[entry.key as String] = entry.value;
      }
    }
  }
  return tokens;
}

dynamic _tokenValue(dynamic node, String path) {
  dynamic current = node;
  for (final segment in path.split('.')) {
    expect(
      current,
      isA<YamlMap>(),
      reason: 'Token "$path" não encontrado no YAML do DESIGN.md.',
    );
    current = (current as YamlMap)[segment];
  }
  expect(current, isNotNull, reason: 'Token "$path" sem valor no DESIGN.md.');
  return current;
}

Set<String> _leafPaths(dynamic node, [String prefix = '']) {
  if (node is! YamlMap) {
    return {prefix};
  }
  final paths = <String>{};
  for (final entry in node.entries) {
    final key = entry.key as String;
    final path = prefix.isEmpty ? key : '$prefix.$key';
    if (entry.value is YamlMap) {
      paths.addAll(_leafPaths(entry.value, path));
    } else {
      paths.add(path);
    }
  }
  return paths;
}

String _normalizeHex(String raw) => raw.trim().toUpperCase();

String _hex(Color color) {
  final rgb = color.toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

double _parsePx(Object? raw, String token) {
  final text = raw.toString().trim();
  expect(
    text.endsWith('px'),
    isTrue,
    reason: 'Token "$token" deveria estar em px, veio "$text".',
  );
  return double.parse(text.substring(0, text.length - 2));
}

num _parseNumber(Object? raw, String token) {
  final text = raw.toString().trim();
  final value = num.tryParse(text);
  expect(value, isNotNull, reason: 'Token "$token" inválido: "$text".');
  return value!;
}

bool _hasTabularFigures(TextStyle style) {
  return style.fontFeatures?.any(
        (feature) => feature.feature == 'tnum' && feature.value == 1,
      ) ??
      false;
}

void main() {
  final tokens = _loadDesignMdTokens();

  group('DESIGN.md × tokens do Design System', () {
    test('extrai os blocos colors, typography, spacing e rounded', () {
      for (final section in const [
        'colors',
        'typography',
        'spacing',
        'rounded',
      ]) {
        expect(
          tokens[section],
          isA<YamlMap>(),
          reason: 'Bloco YAML "$section" ausente no DESIGN.md.',
        );
      }
    });

    test('colors: cada token do DESIGN.md confere com WsColors', () {
      final colors = tokens['colors'] as YamlMap;
      final allPaths = _leafPaths(colors);

      final mapping = <String, Color Function()>{
        'primary': () => WsColors.primary,
        'on-primary': () => WsColors.onPrimary,
        'primary-hover': () => WsColors.primaryDark,
        'primary-container': () => WsColors.primaryTint,
        'secondary': () => WsColors.secondary,
        'success': () => WsColors.success,
        'success-container': () => WsColors.successTint,
        'on-success-container': () => WsColors.successText,
        'warning': () => WsColors.warning,
        'warning-container': () => WsColors.warningTint,
        'on-warning-container': () => WsColors.warningText,
        'error': () => WsColors.error,
        'error-container': () => WsColors.dangerTint,
        'on-error-container': () => WsColors.dangerText,
        'info': () => WsColors.info,
        'info-container': () => WsColors.infoTint,
        'violet': () => WsColors.violet,
        'violet-container': () => WsColors.violetTint,
        'light.background': () => WsColors.surfaceSubtle,
        'light.surface': () => WsColors.surfaceSubtle,
        'light.surface-container-lowest': () => WsColors.surface,
        'light.surface-container-low': () => WsColors.surfaceContainerLow,
        'light.surface-container': () => WsColors.surfaceContainer,
        'light.surface-container-high': () => WsColors.surfaceContainerHigh,
        'light.on-background': () => WsColors.textPrimary,
        'light.on-surface': () => WsColors.textPrimary,
        'light.on-surface-variant': () => WsColors.textSecondary,
        'light.outline': () => WsColors.textMuted,
        'light.outline-variant': () => WsColors.border,
      };

      // Tokens intencionalmente fora do mapeamento (documentados aqui para
      // que um token novo no DESIGN.md force uma decisão explícita).
      const ignored = <String, String>{
        'on-primary-container':
            'Tom de texto sobre primary-container ainda não modelado.',
        'on-secondary': 'Sem token de texto sobre secondary em WsColors.',
        'secondary-container': 'Sem container de secondary em WsColors.',
        'on-secondary-container':
            'Sem token de texto sobre secondary-container em WsColors.',
        'on-success': 'Sem on-color de success em WsColors.',
        'on-warning': 'Sem on-color de warning em WsColors.',
        'on-error': 'Sem on-color de error em WsColors.',
        'on-info': 'Sem on-color de info em WsColors.',
        'on-info-container': 'Sem on-color de info-container em WsColors.',
        'on-violet': 'Sem on-color de violet em WsColors.',
        'on-violet-container': 'Sem on-color de violet-container em WsColors.',
        'dark.background': 'Modo escuro fora de escopo (PRD §2.4).',
        'dark.on-background': 'Modo escuro fora de escopo (PRD §2.4).',
        'dark.surface': 'Modo escuro fora de escopo (PRD §2.4).',
        'dark.surface-container-lowest':
            'Modo escuro fora de escopo (PRD §2.4).',
        'dark.surface-container-low': 'Modo escuro fora de escopo (PRD §2.4).',
        'dark.surface-container': 'Modo escuro fora de escopo (PRD §2.4).',
        'dark.surface-container-high': 'Modo escuro fora de escopo (PRD §2.4).',
        'dark.on-surface': 'Modo escuro fora de escopo (PRD §2.4).',
        'dark.on-surface-variant': 'Modo escuro fora de escopo (PRD §2.4).',
        'dark.outline': 'Modo escuro fora de escopo (PRD §2.4).',
        'dark.outline-variant': 'Modo escuro fora de escopo (PRD §2.4).',
      };

      final unmapped = allPaths.difference(
        mapping.keys.toSet().union(ignored.keys.toSet()),
      );
      expect(
        unmapped,
        isEmpty,
        reason:
            'Tokens de colors no DESIGN.md sem mapeamento: '
            '${unmapped.join(', ')}',
      );
      final stale = mapping.keys
          .toSet()
          .union(ignored.keys.toSet())
          .difference(allPaths);
      expect(
        stale,
        isEmpty,
        reason:
            'Mapeamento aponta tokens ausentes no DESIGN.md: '
            '${stale.join(', ')}',
      );

      for (final MapEntry(key: token, value: getter) in mapping.entries) {
        final expected = _normalizeHex(_tokenValue(colors, token) as String);
        final color = getter();
        expect(
          _hex(color),
          expected,
          reason:
              'Token "colors.$token" diverge: DESIGN.md=$expected, '
              'WsColors=${_hex(color)}.',
        );
      }
    });

    test('typography: cada token do DESIGN.md confere com WsTextStyles', () {
      final typography = tokens['typography'] as YamlMap;
      final allPaths = typography.keys.map((key) => key as String).toSet();

      final mapping = <String, TextStyle>{
        'display-sm': WsTextStyles.displaySm,
        'metric-lg': WsTextStyles.metricLg,
        'headline-md': WsTextStyles.headlineMd,
        'title-sm': WsTextStyles.titleSm,
        'body-md': WsTextStyles.bodyMd,
        'body-sm': WsTextStyles.bodySm,
        'label-lg': WsTextStyles.labelLg,
        'label-md': WsTextStyles.labelMd,
        'mono-md': WsTextStyles.monoMd,
        'mono-sm': WsTextStyles.monoSm,
      };

      expect(
        allPaths,
        equals(mapping.keys.toSet()),
        reason:
            'Tokens de typography no DESIGN.md devem mapear 1:1 em '
            'WsTextStyles.',
      );

      const tabularTokens = {'metric-lg', 'mono-md', 'mono-sm'};

      for (final MapEntry(key: token, value: style) in mapping.entries) {
        final entry = _tokenValue(typography, token) as YamlMap;
        final family = entry['fontFamily'] as String;
        final fontSize = _parsePx(entry['fontSize'], '$token.fontSize');
        final fontWeight = _parseNumber(
          entry['fontWeight'],
          '$token.fontWeight',
        ).toInt();
        final lineHeight = _parsePx(entry['lineHeight'], '$token.lineHeight');
        final letterSpacing = _parsePx(
          entry['letterSpacing'],
          '$token.letterSpacing',
        );

        expect(
          style.fontFamily,
          family,
          reason:
              'Token "typography.$token.fontFamily" diverge: '
              'DESIGN.md=$family, WsTextStyles=${style.fontFamily}.',
        );
        expect(
          style.fontSize,
          closeTo(fontSize, 1e-9),
          reason:
              'Token "typography.$token.fontSize" diverge: '
              'DESIGN.md=$fontSize, WsTextStyles=${style.fontSize}.',
        );
        expect(
          style.fontWeight,
          FontWeight.values[(fontWeight ~/ 100) - 1],
          reason:
              'Token "typography.$token.fontWeight" diverge: '
              'DESIGN.md=$fontWeight, WsTextStyles=${style.fontWeight}.',
        );
        expect(
          style.height,
          closeTo(lineHeight / fontSize, 1e-9),
          reason:
              'Token "typography.$token.height" diverge: '
              'DESIGN.md=${lineHeight / fontSize}, WsTextStyles=${style.height}.',
        );
        expect(
          style.letterSpacing,
          closeTo(letterSpacing, 1e-9),
          reason:
              'Token "typography.$token.letterSpacing" diverge: '
              'DESIGN.md=$letterSpacing, WsTextStyles=${style.letterSpacing}.',
        );
        expect(
          _hasTabularFigures(style),
          tabularTokens.contains(token),
          reason:
              'Token "typography.$token" deve usar tabular figures apenas em '
              'métricas e textos monoespaçados.',
        );
      }
    });

    test('spacing: cada token do DESIGN.md confere com WsSpacing', () {
      final spacing = tokens['spacing'] as YamlMap;
      final allPaths = _leafPaths(spacing);

      final mapping = <String, double>{
        'gutter-xs': WsSpacing.xs,
        'gutter-sm': WsSpacing.sm,
        'gutter-md': WsSpacing.lg,
        'gutter-lg': WsSpacing.xl,
        'gutter-xl': WsSpacing.xxl,
        'section': WsSpacing.section,
        'page-margin': WsSpacing.pageMargin,
      };

      expect(
        allPaths,
        equals(mapping.keys.toSet()),
        reason: 'Tokens de spacing no DESIGN.md devem mapear 1:1 em WsSpacing.',
      );

      for (final MapEntry(key: token, value: expected) in mapping.entries) {
        final actual = _parsePx(_tokenValue(spacing, token), token);
        expect(
          actual,
          closeTo(expected, 1e-9),
          reason:
              'Token "spacing.$token" diverge: DESIGN.md=$actual, '
              'WsSpacing=$expected.',
        );
      }
    });

    test('rounded: cada token do DESIGN.md confere com WsRadius', () {
      final rounded = tokens['rounded'] as YamlMap;
      final allPaths = _leafPaths(rounded);

      final mapping = <String, double>{
        'sm': WsRadius.xs,
        'DEFAULT': WsRadius.sm,
        'md': WsRadius.md,
        'lg': WsRadius.lg,
        'full': WsRadius.pill,
      };

      expect(
        allPaths,
        equals(mapping.keys.toSet()),
        reason: 'Tokens de rounded no DESIGN.md devem mapear 1:1 em WsRadius.',
      );

      for (final MapEntry(key: token, value: expected) in mapping.entries) {
        final actual = _parsePx(_tokenValue(rounded, token), token);
        if (token == 'full') {
          // `WsRadius.pill` mantém 999 (pílula efetiva); o DESIGN.md usa 9999.
          expect(
            actual,
            greaterThanOrEqualTo(999),
            reason: 'Token "rounded.full" deveria ser pílula, veio $actual.',
          );
          expect(
            expected,
            greaterThanOrEqualTo(999),
            reason: 'WsRadius.pill deveria ser pílula, veio $expected.',
          );
          continue;
        }
        expect(
          actual,
          closeTo(expected, 1e-9),
          reason:
              'Token "rounded.$token" diverge: DESIGN.md=$actual, '
              'WsRadius=$expected.',
        );
      }
    });
  });
}
