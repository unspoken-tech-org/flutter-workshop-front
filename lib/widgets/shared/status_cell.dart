import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';

/// Badge de status de OS (nome completo, par cor/fundo de `WsStatusColors`,
/// canto 6px e `labelMd`).
class StatusCell extends StatelessWidget {
  final StatusEnum status;
  final EdgeInsets padding;

  /// Tamanho da fonte; `null` usa o padrão do tema.
  final double? fontSize;

  const StatusCell({
    super.key,
    required this.status,
    this.padding = const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final pair = WsStatusBadge.colorsFor(status);
    final baseStyle = WsTextStyles.labelMd.copyWith(color: pair.foreground);
    final textStyle = fontSize == null
        ? baseStyle
        : baseStyle.copyWith(fontSize: fontSize);
    return Container(
      padding: padding,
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
            style: textStyle,
          ),
        ],
      ),
    );
  }
}
