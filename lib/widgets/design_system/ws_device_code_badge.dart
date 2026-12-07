import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Badge do código do aparelho (`AP-XXXX`): tint primário, borda
/// [WsColors.primaryBorder], texto [WsColors.primaryDark] em `w700`.
class WsDeviceCodeBadge extends StatelessWidget {
  final String code;

  const WsDeviceCodeBadge({super.key, required this.code});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: WsSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(WsRadius.xs),
        border: Border.all(color: WsColors.primaryBorder),
      ),
      child: Text(
        code,
        style: WsTextStyles.badge.copyWith(
          color: WsColors.primaryDark,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
