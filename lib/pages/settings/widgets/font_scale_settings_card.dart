import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';

/// Largura a partir da qual as 4 opções cabem numa linha (e o botão de reset
/// fica à direita do cabeçalho); abaixo dela, grade 2×2 e reset embaixo.
const double _wideBreakpoint = 600;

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
      builder: (context, _) => WsCard(
        semanticsIdentifier: 'settings.fontScale.card',
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= _wideBreakpoint;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: WsSpacing.lg,
              children: [
                _FontScaleHeader(controller: controller, wide: wide),
                _FontScalePresetSelector(controller: controller, wide: wide),
                _FontScalePreview(scale: controller.scale),
                Text(
                  'Preferência salva apenas neste dispositivo.',
                  style: WsTextStyles.caption.copyWith(
                    color: WsColors.textMuted,
                  ),
                ),
              ],
            );
          },
        ),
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
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: WsColors.primaryTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.text_fields_rounded,
                size: 20,
                color: WsColors.primary,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: WsSpacing.xs,
                children: [
                  Text(
                    'Tamanho da fonte',
                    style: WsTextStyles.cardTitle.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Ajuste o tamanho dos textos neste computador. Aplicado '
                    'imediatamente em todas as telas.',
                    style: WsTextStyles.bodySmall.copyWith(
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
          Align(alignment: Alignment.centerRight, child: resetButton),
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
        icon: const Icon(Icons.restart_alt, size: 18),
        label: const Text('Restaurar padrão'),
        style: TextButton.styleFrom(foregroundColor: WsColors.primary),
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

    if (wide) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WsSpacing.sm,
          children: [for (final option in options) Expanded(child: option)],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.sm,
      children: [
        for (var i = 0; i < options.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: WsSpacing.sm,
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

    return Semantics(
      identifier: 'settings.fontScale.option.${preset.key}',
      button: true,
      selected: selected,
      child: Material(
        color: selected ? WsColors.primaryTint : WsColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.sm),
          side: BorderSide(
            color: selected ? WsColors.primary : WsColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: () => unawaited(controller.setPreset(preset)),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: WsSpacing.xs,
              children: [
                Text(
                  preset.label,
                  style: WsTextStyles.bodySmall.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Row(
                  spacing: WsSpacing.xs,
                  children: [
                    Expanded(
                      child: Text(
                        preset.percentLabel,
                        style: WsTextStyles.caption.copyWith(
                          color: selected
                              ? WsColors.primary
                              : WsColors.textSecondary,
                        ),
                      ),
                    ),
                    if (selected)
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: WsColors.primary,
                      ),
                  ],
                ),
              ],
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
    return Container(
      padding: const EdgeInsets.all(WsSpacing.md),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: WsColors.border),
      ),
      child: MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: Column(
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
                  style: WsTextStyles.fieldLabel.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: WsSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: WsColors.warningTint,
                    borderRadius: BorderRadius.circular(WsRadius.pill),
                    border: Border.all(color: WsColors.warningBorder),
                  ),
                  child: Text(
                    'Em bancada',
                    style: WsTextStyles.badge.copyWith(
                      color: WsColors.warningText,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              'Maria Silva · Lava e Seca LG 11kg',
              style: WsTextStyles.cardTitle.copyWith(
                color: WsColors.textPrimary,
              ),
            ),
            Text(
              'Não centrifuga · R\$ 380,00',
              style: WsTextStyles.bodySmall.copyWith(
                color: WsColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
