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
  final bool expired;

  const WsWarrantyBadge({
    super.key,
    this.label = defaultLabel,
    this.showIcon = true,
    this.expired = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = expired ? const Color(0xFFFEE2E2) : WsColors.warrantyBg;
    final border = expired ? const Color(0xFFFCA5A5) : WsColors.warrantyBorder;
    final fg = expired ? WsColors.danger : WsColors.warrantyText;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: WsSpacing.sm + 2,
        vertical: WsSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(WsRadius.pill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: WsSpacing.xs,
        children: [
          if (showIcon)
            Icon(
              expired ? Icons.gpp_bad_outlined : Icons.verified_user_outlined,
              size: 14,
              color: fg,
            ),
          Text(label, style: WsTextStyles.badge.copyWith(color: fg)),
        ],
      ),
    );
  }
}
