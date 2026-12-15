import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_status_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../support/golden_harness.dart';
import 'customers_and_order_details_golden_cases.dart';
import 'home_shell_golden_cases.dart';
import 'primitives_golden_cases.dart';
import 'wave2_desktop_golden_cases.dart';

void main() {
  setUpAll(loadGoldenFonts);
  registerPrimitivesGoldenTests();
  registerHomeShellGoldenTests();
  registerCustomersAndOrderDetailsGoldenTests();
  registerWave2DesktopGoldenTests();

  testWidgets('typography_specimen', (tester) async {
    final previousComparator = goldenFileComparator;
    goldenFileComparator = installGoldenComparator();
    addTearDown(() => goldenFileComparator = previousComparator);

    await pumpGoldenWidget(tester, child: const _TypographySpecimen());

    await expectLater(
      find.byKey(const Key('typography-specimen-root')),
      matchesGoldenFile('typography_specimen.png'),
    );
  });
}

class _StyleSample {
  const _StyleSample(this.name, this.style, this.sample);

  final String name;
  final TextStyle style;
  final String sample;
}

const _samples = <_StyleSample>[
  _StyleSample('displaySm', WsTextStyles.displaySm, 'Bancada — Precisão'),
  _StyleSample('metricLg', WsTextStyles.metricLg, '128 OS · R\$ 48.250,00'),
  _StyleSample('headlineMd', WsTextStyles.headlineMd, 'Ordens de serviço'),
  _StyleSample('titleSm', WsTextStyles.titleSm, 'Aguardando aprovação'),
  _StyleSample(
    'bodyMd',
    WsTextStyles.bodyMd,
    'Cliente aprovou o orçamento e aguarda a retirada do aparelho.',
  ),
  _StyleSample(
    'bodySm',
    WsTextStyles.bodySm,
    'Atualizado em 06/12 15:36 por Marina',
  ),
  _StyleSample('labelLg', WsTextStyles.labelLg, 'Buscar ordens de serviço'),
  _StyleSample('labelMd', WsTextStyles.labelMd, 'STATUS · PRIORIDADE'),
  _StyleSample('monoMd', WsTextStyles.monoMd, 'OS-0001 · AP-1 · 06/12 15:36'),
  _StyleSample('monoSm', WsTextStyles.monoSm, 'SN-9F2K-0031'),
];

const _colorSamples = <(String, Color)>[
  ('primary', WsColors.primary),
  ('primaryDark', WsColors.primaryDark),
  ('primaryLight', WsColors.primaryLight),
  ('primaryTint', WsColors.primaryTint),
  ('primaryBorder', WsColors.primaryBorder),
  ('secondary', WsColors.secondary),
  ('textPrimary', WsColors.textPrimary),
  ('textSecondary', WsColors.textSecondary),
  ('textMuted', WsColors.textMuted),
  ('border', WsColors.border),
  ('borderStrong', WsColors.borderStrong),
  ('surfaceSubtle', WsColors.surfaceSubtle),
  ('surface', WsColors.surface),
  ('surfaceHover', WsColors.surfaceHover),
  ('surfaceContainerLow', WsColors.surfaceContainerLow),
  ('surfaceContainer', WsColors.surfaceContainer),
  ('surfaceContainerHigh', WsColors.surfaceContainerHigh),
  ('success', WsColors.success),
  ('successTint', WsColors.successTint),
  ('successText', WsColors.successText),
  ('warning', WsColors.warning),
  ('warningTint', WsColors.warningTint),
  ('warningText', WsColors.warningText),
  ('error', WsColors.error),
  ('danger', WsColors.danger),
  ('dangerTint', WsColors.dangerTint),
  ('dangerText', WsColors.dangerText),
  ('info', WsColors.info),
  ('infoTint', WsColors.infoTint),
  ('violet', WsColors.violet),
  ('violetTint', WsColors.violetTint),
  ('violetBorder', WsColors.violetBorder),
];

const _statusSamples = <(String, WsStatusColorPair)>[
  ('novo', WsStatusColors.novo),
  ('emAndamento', WsStatusColors.emAndamento),
  ('aguardando', WsStatusColors.aguardando),
  ('aprovado', WsStatusColors.aprovado),
  ('naoAprovado', WsStatusColors.naoAprovado),
  ('pronto', WsStatusColors.pronto),
  ('entregue', WsStatusColors.entregue),
  ('descartado', WsStatusColors.descartado),
];

class _TypographySpecimen extends StatelessWidget {
  const _TypographySpecimen();

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: const Key('typography-specimen-root'),
      child: Material(
        color: WsColors.surfaceSubtle,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(WsSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WsSpacing.lg,
            children: [
              Row(
                children: [
                  const Icon(
                    Symbols.construction,
                    size: 24,
                    color: WsColors.primary,
                  ),
                  const SizedBox(width: WsSpacing.sm),
                  Text(
                    'Bancada — Precisão Técnica · specimen',
                    style: WsTextStyles.headlineMd.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                ],
              ),
              for (final sample in _samples)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 176,
                      child: Text(
                        sample.name,
                        style: WsTextStyles.monoSm.copyWith(
                          color: WsColors.textMuted,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        sample.sample,
                        style: sample.style.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              Text(
                'WsColors',
                style: WsTextStyles.titleSm.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              Wrap(
                spacing: WsSpacing.sm,
                runSpacing: WsSpacing.sm,
                children: [
                  for (final (name, color) in _colorSamples)
                    _ColorSwatch(name: name, color: color),
                ],
              ),
              Text(
                'WsStatusColors',
                style: WsTextStyles.titleSm.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              Wrap(
                spacing: WsSpacing.sm,
                runSpacing: WsSpacing.sm,
                children: [
                  for (final (name, pair) in _statusSamples)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: WsSpacing.md,
                        vertical: WsSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: pair.background,
                        borderRadius: BorderRadius.circular(WsRadius.xs),
                        border: Border.all(color: WsColors.border),
                      ),
                      child: Text(
                        name,
                        style: WsTextStyles.labelMd.copyWith(
                          color: pair.foreground,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Container(
            height: 28,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(WsRadius.xs),
              border: Border.all(color: WsColors.border),
            ),
          ),
          Text(
            name,
            style: WsTextStyles.monoSm.copyWith(color: WsColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
