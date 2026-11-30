import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

class StatusCell extends StatelessWidget {
  final StatusEnum status;
  final EdgeInsets padding;

  /// Tamanho da fonte; `null` usa o padrão do tema.
  final double? fontSize;

  const StatusCell({
    super.key,
    required this.status,
    this.padding = const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final (backgroundColor, borderColor, textColor) = status.colors;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        status.displayName,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}
