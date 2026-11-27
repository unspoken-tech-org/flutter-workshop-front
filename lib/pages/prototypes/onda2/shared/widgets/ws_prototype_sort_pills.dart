import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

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

/// Reusable direct sort pills ("Ordenação 3") with ↑/↓ direction indicator.
class WsPrototypeSortPills<T> extends StatelessWidget {
  final List<WsSortPillOption<T>> options;
  final T selectedValue;
  final bool ascending;
  final ValueChanged<T> onSelect;
  final String prefixLabel;

  const WsPrototypeSortPills({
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
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          prefixLabel,
          style: WsTextStyles.caption.copyWith(
            color: Colors.grey.shade700,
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
    return Semantics(
      identifier: option.semanticsIdentifier,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? WsColors.primary.withValues(alpha: 0.1)
                : WsColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? WsColors.primary : Colors.grey.shade300,
              width: selected ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                option.label,
                style: WsTextStyles.caption.copyWith(
                  color: selected ? WsColors.primaryDark : WsColors.dark,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                Icon(
                  ascending ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 13,
                  color: WsColors.primaryDark,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
