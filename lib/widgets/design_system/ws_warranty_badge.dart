import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Badge de garantia ("Dentro da garantia") com o tint verde do Design
/// System e padding uniforme.
class WsWarrantyBadge extends StatelessWidget {
  static const String defaultLabel = 'Dentro da garantia';

  final String label;
  final bool showIcon;

  const WsWarrantyBadge({
    super.key,
    this.label = defaultLabel,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: WsSpacing.sm + 2,
        vertical: WsSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: WsColors.warrantyBg,
        borderRadius: BorderRadius.circular(WsRadius.pill),
        border: Border.all(color: WsColors.warrantyBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: WsSpacing.xs,
        children: [
          if (showIcon)
            const Icon(
              Icons.verified_user_outlined,
              size: 14,
              color: WsColors.warrantyText,
            ),
          Text(
            label,
            style: WsTextStyles.badge.copyWith(color: WsColors.warrantyText),
          ),
        ],
      ),
    );
  }
}
