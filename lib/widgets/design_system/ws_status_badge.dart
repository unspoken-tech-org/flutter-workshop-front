import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_status_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

/// Badge de status de OS com nome completo e o par cor/fundo de
/// [WsStatusColors], no canto de 6px do Design System "Bancada".
///
/// `unknown` (status não reconhecido) usa o tom neutro de apoio.
class WsStatusBadge extends StatelessWidget {
  final StatusEnum status;
  final double? fontSize;

  const WsStatusBadge({super.key, required this.status, this.fontSize});

  /// Par cor de texto / fundo do status.
  static WsStatusColorPair colorsFor(StatusEnum status) => switch (status) {
    StatusEnum.newDevice => WsStatusColors.novo,
    StatusEnum.inProgress => WsStatusColors.emAndamento,
    StatusEnum.waitingApproval => WsStatusColors.aguardando,
    StatusEnum.approved => WsStatusColors.aprovado,
    StatusEnum.notApproved => WsStatusColors.naoAprovado,
    StatusEnum.ready => WsStatusColors.pronto,
    StatusEnum.delivered => WsStatusColors.entregue,
    StatusEnum.disposed => WsStatusColors.descartado,
    StatusEnum.unknown => const WsStatusColorPair(
      foreground: WsColors.textSecondary,
      background: WsColors.surfaceContainerLow,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final pair = colorsFor(status);
    final textStyle = WsTextStyles.labelMd.copyWith(color: pair.foreground);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: pair.background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: pair.foreground,
              shape: BoxShape.circle,
            ),
          ),
          Text(
            status.displayName,
            overflow: TextOverflow.ellipsis,
            style: fontSize == null
                ? textStyle
                : textStyle.copyWith(fontSize: fontSize),
          ),
        ],
      ),
    );
  }
}
