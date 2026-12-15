import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_status_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Largura a partir da qual o botão de reset fica à direita do cabeçalho;
/// abaixo dela, vai para a linha de baixo.
const double _headerWideBreakpoint = 600;

/// Largura a partir da qual as 4 opções cabem numa linha (Stitch: 4 colunas
/// no desktop; abaixo disso, grade 2×2).
const double _gridWideBreakpoint = 800;

/// Largura a partir da qual a prévia usa o layout horizontal (Stitch: `sm`).
const double _previewRowBreakpoint = 600;

/// Card "Tamanho da fonte" no topo de Configurações.
///
/// Aplicação global: o `MediaQuery.textScaler` do card vem de
/// `lib/main.dart`; a prévia repete o valor localmente para ficar viva também
/// em testes isolados do widget.
class FontScaleSettingsCard extends StatelessWidget {
  const FontScaleSettingsCard({super.key, required this.controller});

  final FontScaleController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final mobile = MediaQuery.sizeOf(context).width < 800;
          final compactPadding = constraints.maxWidth < 640;
          final headerWide = constraints.maxWidth >= _headerWideBreakpoint;
          final gridWide = constraints.maxWidth >= _gridWideBreakpoint;
          return WsCard(
            semanticsIdentifier: 'settings.fontScale.card',
            padding: EdgeInsets.all(mobile ? 16 : (compactPadding ? 20 : 24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: mobile ? 16 : 20,
              children: [
                _FontScaleHeader(controller: controller, wide: headerWide),
                _FontScalePresetSelector(
                  controller: controller,
                  wide: gridWide,
                ),
                _FontScalePreview(scale: controller.scale),
                Text(
                  'Preferência salva apenas neste dispositivo.',
                  style: WsTextStyles.labelMd.copyWith(
                    fontWeight: FontWeight.w400,
                    color: WsColors.textMuted,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FontScaleHeader extends StatelessWidget {
  const _FontScaleHeader({required this.controller, required this.wide});

  final FontScaleController controller;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final resetButton = controller.isDefault
        ? null
        : _ResetToDefaultButton(controller: controller);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.sm,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.md,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: WsColors.primaryTint,
                borderRadius: BorderRadius.circular(WsRadius.sm),
              ),
              child: const Icon(
                Symbols.text_fields,
                size: 20,
                color: WsColors.primary,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    'Tamanho da fonte',
                    style: WsTextStyles.headlineMd.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Ajuste o tamanho dos textos neste aparelho. Aplicado '
                    'imediatamente em todas as telas.',
                    style: WsTextStyles.bodySm.copyWith(
                      color: WsColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (wide && resetButton != null) resetButton,
          ],
        ),
        if (!wide && resetButton != null)
          Align(
            alignment: MediaQuery.sizeOf(context).width < 800
                ? Alignment.centerLeft
                : Alignment.centerRight,
            child: resetButton,
          ),
      ],
    );
  }
}

class _ResetToDefaultButton extends StatelessWidget {
  const _ResetToDefaultButton({required this.controller});

  final FontScaleController controller;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'settings.fontScale.reset',
      button: true,
      child: TextButton.icon(
        onPressed: () => unawaited(controller.resetToDefault()),
        icon: const Icon(Symbols.restart_alt, size: 16),
        label: const Text('Restaurar padrão'),
        style: TextButton.styleFrom(
          foregroundColor: WsColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          iconSize: 16,
          textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

class _FontScalePresetSelector extends StatelessWidget {
  const _FontScalePresetSelector({
    required this.controller,
    required this.wide,
  });

  final FontScaleController controller;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final preset in WsFontScale.values)
        _FontScaleOption(controller: controller, preset: preset),
    ];
    final spacing = MediaQuery.sizeOf(context).width < 800
        ? 10.0
        : WsSpacing.md;

    if (wide) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: spacing,
          children: [for (final option in options) Expanded(child: option)],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: [
        for (var i = 0; i < options.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: spacing,
              children: [
                Expanded(child: options[i]),
                Expanded(child: options[i + 1]),
              ],
            ),
          ),
      ],
    );
  }
}

class _FontScaleOption extends StatelessWidget {
  const _FontScaleOption({required this.controller, required this.preset});

  final FontScaleController controller;
  final WsFontScale preset;

  @override
  Widget build(BuildContext context) {
    final selected = controller.current == preset;
    final foreground = selected ? WsColors.primary : WsColors.textPrimary;
    final mobile = MediaQuery.sizeOf(context).width < 800;

    return Semantics(
      identifier: 'settings.fontScale.option.${preset.key}',
      button: true,
      selected: selected,
      child: Material(
        color: selected ? WsColors.primaryTint : WsColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.md),
          side: BorderSide(
            color: selected ? WsColors.primary : WsColors.border,
          ),
        ),
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: () => unawaited(controller.setPreset(preset)),
          hoverColor: selected ? WsColors.primaryTint : WsColors.surfaceSubtle,
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: mobile ? 56 : 0),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: mobile ? 14 : 16,
                vertical: mobile ? 10 : 12,
              ),
              child: Row(
                spacing: WsSpacing.sm,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        Text(
                          preset.label,
                          style: WsTextStyles.titleSm.copyWith(
                            color: foreground,
                          ),
                        ),
                        Text(
                          preset.percentLabel,
                          style: WsTextStyles.labelMd.copyWith(
                            fontFamily: WsFonts.mono,
                            color: selected
                                ? WsColors.primary
                                : WsColors.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    const Icon(
                      Symbols.check_circle,
                      fill: 1,
                      size: 18,
                      color: WsColors.primary,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FontScalePreview extends StatelessWidget {
  const _FontScalePreview({required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 800;
    return Container(
      padding: EdgeInsets.all(mobile ? 14 : WsSpacing.lg),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(mobile ? WsRadius.md : WsRadius.sm),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.sm,
        children: [
          Text(
            'PRÉVIA AO VIVO',
            style: WsTextStyles.labelMd.copyWith(
              color: WsColors.textMuted,
              letterSpacing: 0.6,
            ),
          ),
          MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: Container(
              width: mobile ? double.infinity : null,
              padding: EdgeInsets.all(mobile ? 12 : 14),
              decoration: BoxDecoration(
                color: WsColors.surface,
                borderRadius: BorderRadius.circular(WsRadius.sm),
                border: Border.all(color: WsColors.border),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= _previewRowBreakpoint;
                  final left = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: WsSpacing.xs,
                    children: [
                      Wrap(
                        spacing: WsSpacing.sm,
                        runSpacing: WsSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '#1042',
                            style: WsTextStyles.bodySm.copyWith(
                              fontFamily: WsFonts.mono,
                              fontWeight: FontWeight.w600,
                              color: WsColors.textPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const _FontPreviewStatusPill(),
                        ],
                      ),
                      Text(
                        'Maria Silva · Lava e Seca LG 11kg',
                        style: WsTextStyles.titleSm.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                    ],
                  );
                  final right = Text.rich(
                    TextSpan(
                      style: WsTextStyles.bodySm.copyWith(
                        fontFamily: WsFonts.mono,
                        color: WsColors.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      children: const [
                        TextSpan(text: 'Não centrifuga · '),
                        TextSpan(
                          text: r'R$ 380,00',
                          style: TextStyle(
                            color: WsColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      spacing: WsSpacing.lg,
                      children: [
                        Expanded(child: left),
                        Flexible(child: right),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: mobile ? 6 : WsSpacing.sm,
                    children: [left, right],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FontPreviewStatusPill extends StatelessWidget {
  const _FontPreviewStatusPill();

  @override
  Widget build(BuildContext context) {
    const pair = WsStatusColors.emAndamento;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: pair.background,
        borderRadius: BorderRadius.circular(WsRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: pair.foreground,
              shape: BoxShape.circle,
            ),
          ),
          Text(
            'Em bancada',
            style: WsTextStyles.labelMd.copyWith(color: pair.foreground),
          ),
        ],
      ),
    );
  }
}
