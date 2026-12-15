import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';

/// Opção de um [WsSortPills].
class WsSortPillOption<T> {
  final T value;
  final String label;
  final String semanticsIdentifier;

  const WsSortPillOption({
    required this.value,
    required this.label,
    required this.semanticsIdentifier,
  });
}

/// Pílulas de ordenação diretas: a selecionada mostra a direção (`↑`/`↓`).
///
/// Tocar a pílula selecionada costuma inverter a direção; essa regra fica
/// com quem trata [onSelect].
class WsSortPills<T> extends StatelessWidget {
  final List<WsSortPillOption<T>> options;
  final T selectedValue;
  final bool ascending;
  final ValueChanged<T> onSelect;
  final String prefixLabel;

  /// Modo compacto (celular): uma linha só, sem [prefixLabel], para caber
  /// ao lado de outro conteúdo ou rolar na horizontal.
  final bool compact;

  const WsSortPills({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.ascending,
    required this.onSelect,
    this.prefixLabel = 'Ordenar:',
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final pills = [
      for (final option in options)
        _SortPill<T>(
          option: option,
          selected: option.value == selectedValue,
          ascending: ascending,
          onTap: () => onSelect(option.value),
        ),
    ];

    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: WsSpacing.sm,
        children: pills,
      );
    }

    return Wrap(
      spacing: WsSpacing.sm,
      runSpacing: WsTouchTarget.isMobile(context) ? 0 : 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          prefixLabel,
          style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
        ),
        ...pills,
      ],
    );
  }
}

class _SortPill<T> extends StatelessWidget {
  final WsSortPillOption<T> option;
  final bool selected;
  final bool ascending;
  final VoidCallback onTap;

  const _SortPill({
    required this.option,
    required this.selected,
    required this.ascending,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? WsColors.primary : WsColors.textSecondary;

    return Semantics(
      identifier: option.semanticsIdentifier,
      button: true,
      selected: selected,
      child: WsTouchTarget(
        child: Material(
          color: selected ? WsColors.primaryTint : WsColors.surface,
          shape: StadiumBorder(
            side: BorderSide(
              color: selected ? WsColors.primaryBorder : WsColors.border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            onTap: onTap,
            hoverColor: WsColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(WsRadius.pill),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: WsSpacing.xs,
                  children: [
                    Text(
                      option.label,
                      style: WsTextStyles.labelMd.copyWith(color: foreground),
                    ),
                    if (selected)
                      Icon(
                        ascending ? Icons.arrow_upward : Icons.arrow_downward,
                        size: 14,
                        color: foreground,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
