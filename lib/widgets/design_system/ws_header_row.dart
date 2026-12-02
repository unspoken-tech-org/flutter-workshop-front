import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';

/// Linha de cabeçalho com conteúdo à esquerda e ações à direita.
///
/// Abaixo de [breakpoint] as ações vão para baixo do conteúdo, para o título
/// não ficar espremido em telas estreitas.
class WsHeaderRow extends StatelessWidget {
  static const double defaultBreakpoint = 600;

  final Widget leading;
  final Widget trailing;
  final double breakpoint;

  const WsHeaderRow({
    super.key,
    required this.leading,
    required this.trailing,
    this.breakpoint = defaultBreakpoint,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WsSpacing.md,
            children: [leading, trailing],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.md,
          children: [
            Expanded(child: leading),
            trailing,
          ],
        );
      },
    );
  }
}
