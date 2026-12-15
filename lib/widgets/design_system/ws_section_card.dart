import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Card de seção do Design System "Bancada".
///
/// Cabeçalho com ícone num círculo de 36px (`primaryTint`/`primary`), título
/// `titleSm` em Plus Jakarta Sans, subtítulo `bodySm` e divisor de 1px
/// `border`. O corpo recebe padding de 20px.
class WsSectionCard extends StatelessWidget {
  final IconData? icon;
  final String? title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry bodyPadding;

  const WsSectionCard({
    super.key,
    this.icon,
    this.title,
    this.subtitle,
    required this.child,
    this.trailing,
    this.bodyPadding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    final hasHeader = title != null || subtitle != null || icon != null;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasHeader) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              spacing: 12,
              children: [
                if (icon != null)
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: WsColors.primaryTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 20, color: WsColors.primary),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 1,
                    children: [
                      if (title != null)
                        Text(
                          title!,
                          style: WsTextStyles.titleSm.copyWith(
                            color: WsColors.textPrimary,
                          ),
                        ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: WsTextStyles.bodySm.copyWith(
                            color: WsColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: WsColors.border),
        ],
        Padding(padding: bodyPadding, child: child),
      ],
    );

    return Material(
      color: WsColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(WsRadius.md)),
        side: BorderSide(color: WsColors.border),
      ),
      child: content,
    );
  }
}
