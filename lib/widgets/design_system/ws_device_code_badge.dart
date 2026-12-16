import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Badge do código do aparelho (`AP-XXXX`): fundo `surface`, borda
/// [WsColors.border], raio [WsRadius.xs], texto `textPrimary` em JetBrains
/// Mono (`text-label-md` do Stitch).
class WsDeviceCodeBadge extends StatelessWidget {
  final String code;

  const WsDeviceCodeBadge({super.key, required this.code});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.xs),
        border: Border.all(color: WsColors.border),
      ),
      child: Text(
        code,
        style: WsTextStyles.labelMd.copyWith(
          fontFamily: WsFonts.mono,
          fontWeight: FontWeight.w600,
          color: WsColors.textPrimary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
