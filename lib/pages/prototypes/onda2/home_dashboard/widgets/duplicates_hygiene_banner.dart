import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Faixa de duplicados pendentes (D-16, variação B3): uma linha discreta no
/// tom primário claro; a faixa inteira leva à tela de Duplicados.
class DuplicatesHygieneBanner extends StatelessWidget {
  final int pendingCount;
  final VoidCallback onReview;

  const DuplicatesHygieneBanner({
    super.key,
    required this.pendingCount,
    required this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'proto.homeDashboard.duplicatesReview',
      button: true,
      child: Material(
        color: WsColors.primaryTint,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.md),
          side: const BorderSide(color: WsColors.primaryBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onReview,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: WsSpacing.sm,
              children: [
                const Icon(Icons.merge_type, size: 18, color: WsColors.primary),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$pendingCount',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const TextSpan(
                          text: ' possíveis aparelhos duplicados para revisar',
                        ),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                    style: WsTextStyles.body2.copyWith(
                      color: WsColors.primaryDark,
                    ),
                  ),
                ),
                Text(
                  'Revisar',
                  style: WsTextStyles.body2.copyWith(
                    color: WsColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: WsColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
