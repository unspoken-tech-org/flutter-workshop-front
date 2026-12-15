import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Cabeçalho padrão de página: título, subtítulo opcional e ação primária à
/// direita.
///
/// Abaixo de [compactBreakpoint] a ação vai para baixo do título. O widget de
/// [action] carrega o próprio `Semantics(identifier: ...)`.
class WsPageHeader extends StatelessWidget {
  static const double compactBreakpoint = 460;

  final String title;
  final String? subtitle;
  final Widget? action;

  const WsPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final texts = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.xs,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: WsTextStyles.displaySm.copyWith(color: WsColors.textPrimary),
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: WsTextStyles.bodyMd.copyWith(color: WsColors.textSecondary),
          ),
      ],
    );

    if (action == null) return texts;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < compactBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WsSpacing.md,
            children: [texts, action!],
          );
        }
        return Row(
          spacing: WsSpacing.lg,
          children: [
            Expanded(child: texts),
            action!,
          ],
        );
      },
    );
  }
}
