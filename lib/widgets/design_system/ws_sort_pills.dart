import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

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

  const WsSortPills({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.ascending,
    required this.onSelect,
    this.prefixLabel = 'Ordenar:',
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: WsSpacing.sm,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          prefixLabel,
          style: WsTextStyles.caption.copyWith(
            color: WsColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        for (final option in options)
          _SortPill<T>(
            option: option,
            selected: option.value == selectedValue,
            ascending: ascending,
            onTap: () => onSelect(option.value),
          ),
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
    final foreground = selected ? WsColors.primaryDark : WsColors.textPrimary;

    return Semantics(
      identifier: option.semanticsIdentifier,
      button: true,
      selected: selected,
      child: Material(
        color: selected ? WsColors.primaryTint : WsColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? WsColors.primary : WsColors.border,
            width: selected ? 1.4 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(WsRadius.pill),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: WsSpacing.xs,
              children: [
                Text(
                  option.label,
                  style: WsTextStyles.caption.copyWith(
                    color: foreground,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                if (selected)
                  Icon(
                    ascending ? Icons.arrow_upward : Icons.arrow_downward,
                    size: 13,
                    color: foreground,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
