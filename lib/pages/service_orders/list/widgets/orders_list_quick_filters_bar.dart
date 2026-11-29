import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Official quick filters bar ("Filtros 1"): outlined pills with colored
/// semantic dot + active soft fill + count.
class OrdersListQuickFiltersBar extends StatelessWidget {
  final bool onlyOpenActive;
  final bool onlyUrgencyActive;
  final bool onlyRevisionActive;
  final int? openCount;
  final int? urgencyCount;
  final int? revisionCount;
  final VoidCallback onToggleOnlyOpen;
  final VoidCallback onToggleUrgency;
  final VoidCallback onToggleRevision;

  const OrdersListQuickFiltersBar({
    super.key,
    required this.onlyOpenActive,
    required this.onlyUrgencyActive,
    required this.onlyRevisionActive,
    this.openCount,
    this.urgencyCount,
    this.revisionCount,
    required this.onToggleOnlyOpen,
    required this.onToggleUrgency,
    required this.onToggleRevision,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _OutlinedDotFilterPill(
          semanticsId: 'ordersList.quick.onlyOpen',
          label: _withCount('Apenas OS abertas', openCount),
          dotColor: WsColors.primary,
          selected: onlyOpenActive,
          onTap: onToggleOnlyOpen,
        ),
        _OutlinedDotFilterPill(
          semanticsId: 'ordersList.quick.urgency',
          label: _withCount('Urgentes', urgencyCount),
          dotColor: WsColors.danger,
          selected: onlyUrgencyActive,
          onTap: onToggleUrgency,
        ),
        _OutlinedDotFilterPill(
          semanticsId: 'ordersList.quick.revision',
          label: _withCount('Em revisão', revisionCount),
          dotColor: WsColors.primary,
          selected: onlyRevisionActive,
          onTap: onToggleRevision,
        ),
      ],
    );
  }
}

String _withCount(String label, int? count) =>
    count == null ? label : '$label ($count)';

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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? dotColor.withValues(alpha: 0.1)
                : WsColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? dotColor : WsColors.border,
              width: selected ? 1.4 : 1.0,
            ),
          ),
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
                style: WsTextStyles.body2.copyWith(
                  fontSize: 13,
                  color: selected ? dotColor : WsColors.dark,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
