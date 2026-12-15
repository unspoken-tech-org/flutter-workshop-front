import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';

/// Badge de status de OS usado nas listas; delega a [WsStatusBadge].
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
  Widget build(BuildContext context) =>
      WsStatusBadge(status: status, padding: padding, fontSize: fontSize);
}
