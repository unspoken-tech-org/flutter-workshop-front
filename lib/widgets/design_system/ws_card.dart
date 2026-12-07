import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';

/// Card padrão do Design System: fundo branco, sem sombra, borda de 1px
/// [WsColors.border] e raio [WsRadius.md].
///
/// Quando [onTap] é informado, o card fica clicável e exige
/// [semanticsIdentifier] (`<page>.<element>`).
class WsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticsIdentifier;

  /// Cor da borda; use [WsColors.primaryBorder] para estado selecionado.
  final Color borderColor;
  final Color color;

  const WsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(WsSpacing.lg),
    this.onTap,
    this.semanticsIdentifier,
    this.borderColor = WsColors.border,
    this.color = WsColors.surface,
  }) : assert(
         onTap == null || semanticsIdentifier != null,
         'Um WsCard clicável precisa de semanticsIdentifier.',
       );

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    final card = Material(
      color: color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WsRadius.md),
        side: BorderSide(color: borderColor),
      ),
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              hoverColor: WsColors.surfaceSubtle,
              splashColor: WsColors.primaryOverlay,
              highlightColor: WsColors.primaryOverlay,
              child: content,
            ),
    );

    if (semanticsIdentifier == null) return card;
    return Semantics(
      identifier: semanticsIdentifier,
      button: onTap != null,
      child: card,
    );
  }
}
