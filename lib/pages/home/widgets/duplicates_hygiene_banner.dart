import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Banner de higienização de aparelhos duplicados (Stitch: faixa amarela com
/// ícone `merge`, título, descrição e botão "Revisar duplicados").
class DuplicatesHygieneBanner extends StatelessWidget {
  final int pendingCount;
  final VoidCallback onReview;

  const DuplicatesHygieneBanner({
    super.key,
    required this.pendingCount,
    required this.onReview,
  });

  String get _title => pendingCount == 1
      ? '1 grupo de aparelhos possivelmente duplicado'
      : '$pendingCount grupos de aparelhos possivelmente duplicados';

  @override
  Widget build(BuildContext context) {
    final borderColor = WsColors.warning.withValues(alpha: 0.25);
    final textBlock = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 12,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: WsColors.surface,
            borderRadius: BorderRadius.circular(WsRadius.sm),
            border: Border.all(color: borderColor),
          ),
          child: const Icon(Symbols.merge, size: 20, color: WsColors.warning),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                _title,
                style: WsTextStyles.titleSm.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              Text(
                'Revise e unifique cadastros repetidos para manter o histórico '
                'completo de cada aparelho.',
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final button = Semantics(
      identifier: 'home.duplicatesReview',
      button: true,
      child: Material(
        color: WsColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.sm),
          side: BorderSide(color: borderColor),
        ),
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onReview,
          hoverColor: WsColors.warning.withValues(alpha: 0.10),
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Text(
                  'Revisar duplicados',
                  style: WsTextStyles.bodySm.copyWith(
                    color: WsColors.warning,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Icon(
                  Symbols.arrow_forward,
                  size: 16,
                  color: WsColors.warning,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Material(
      color: WsColors.warningTint,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WsRadius.md),
        side: BorderSide(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: WsSpacing.lg,
          vertical: 14,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 640) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: WsSpacing.md,
                children: [textBlock, button],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: WsSpacing.md,
              children: [
                Expanded(child: textBlock),
                button,
              ],
            );
          },
        ),
      ),
    );
  }
}
