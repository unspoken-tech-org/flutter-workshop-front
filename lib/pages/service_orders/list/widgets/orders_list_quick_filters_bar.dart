import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';

/// Quick filters bar ("Filtros 1"): outlined pills with a colored semantic dot,
/// primary soft fill when active and no counters (API has no count endpoint).
class OrdersListQuickFiltersBar extends StatelessWidget {
  final bool onlyOpenActive;
  final bool onlyUrgencyActive;
  final bool onlyRevisionActive;
  final VoidCallback onToggleOnlyOpen;
  final VoidCallback onToggleUrgency;
  final VoidCallback onToggleRevision;

  /// Modo compacto (celular): uma linha sem quebra e o rótulo curto "Abertas".
  final bool compact;

  const OrdersListQuickFiltersBar({
    super.key,
    required this.onlyOpenActive,
    required this.onlyUrgencyActive,
    required this.onlyRevisionActive,
    required this.onToggleOnlyOpen,
    required this.onToggleUrgency,
    required this.onToggleRevision,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final pills = [
      _OutlinedDotFilterPill(
        semanticsId: 'ordersList.quick.onlyOpen',
        label: compact ? 'Abertas' : 'Apenas OS abertas',
        dotColor: WsColors.primary,
        selected: onlyOpenActive,
        onTap: onToggleOnlyOpen,
      ),
      _OutlinedDotFilterPill(
        semanticsId: 'ordersList.quick.urgency',
        label: 'Urgentes',
        dotColor: WsColors.danger,
        selected: onlyUrgencyActive,
        onTap: onToggleUrgency,
      ),
      _OutlinedDotFilterPill(
        semanticsId: 'ordersList.quick.revision',
        label: 'Em revisão',
        dotColor: WsColors.violet,
        selected: onlyRevisionActive,
        onTap: onToggleRevision,
      ),
    ];

    if (compact) {
      return Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: pills);
    }

    return Wrap(spacing: 8, runSpacing: 8, children: pills);
  }
}

class _OutlinedDotFilterPill extends StatelessWidget {
  final String semanticsId;
  final String label;
  final Color dotColor;
  final bool selected;
  final VoidCallback onTap;

  const _OutlinedDotFilterPill({
    required this.semanticsId,
    required this.label,
    required this.dotColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsId,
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
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: WsTextStyles.bodySm.copyWith(
                      fontWeight: FontWeight.w500,
                      color: selected ? WsColors.primary : WsColors.textPrimary,
                    ),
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
