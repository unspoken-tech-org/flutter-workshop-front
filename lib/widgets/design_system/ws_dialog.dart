import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

/// Botão do rodapé de um [WsDialog].
class WsDialogAction {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String semanticsIdentifier;

  /// Pinta a ação primária com [WsColors.danger] (ex.: excluir, unificar).
  final bool destructive;

  const WsDialogAction({
    required this.label,
    required this.onPressed,
    required this.semanticsIdentifier,
    this.icon,
    this.destructive = false,
  });
}

/// Container padrão de modal do Design System.
///
/// Header com badge circular, título, subtítulo e botão fechar; corpo
/// rolável entre divisores suaves; rodapé com a ação secundária
/// (`OutlinedButton`) e a primária (`FilledButton`).
///
/// O fechar usa o identificador `<semanticsPrefix>.close` e, sem [onClose],
/// apenas fecha o diálogo.
class WsDialog extends StatelessWidget {
  static const double defaultMaxWidth = 540;
  static const double wideMaxWidth = 580;

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget body;
  final WsDialogAction? primaryAction;
  final WsDialogAction? secondaryAction;
  final String semanticsPrefix;
  final VoidCallback? onClose;
  final double maxWidth;

  const WsDialog({
    super.key,
    required this.title,
    required this.body,
    required this.semanticsPrefix,
    this.subtitle,
    this.icon,
    this.primaryAction,
    this.secondaryAction,
    this.onClose,
    this.maxWidth = defaultMaxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final hasFooter = primaryAction != null || secondaryAction != null;

    return Dialog(
      backgroundColor: WsColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(WsSpacing.lg),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WsRadius.lg),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _WsDialogHeader(
              title: title,
              subtitle: subtitle,
              icon: icon,
              closeIdentifier: '$semanticsPrefix.close',
              onClose: onClose ?? () => Navigator.of(context).maybePop(),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(WsSpacing.xl),
                child: body,
              ),
            ),
            if (hasFooter) ...[
              const Divider(height: 1),
              _WsDialogFooter(
                primaryAction: primaryAction,
                secondaryAction: secondaryAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WsDialogHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final String closeIdentifier;
  final VoidCallback onClose;

  const _WsDialogHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.closeIdentifier,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        WsSpacing.xl,
        WsSpacing.xl,
        WsSpacing.md,
        WsSpacing.lg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.md,
        children: [
          if (icon != null)
            CircleAvatar(
              radius: 20,
              backgroundColor: WsColors.primaryTint,
              foregroundColor: WsColors.primary,
              child: Icon(icon, size: 22),
            ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: WsSpacing.xs,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: WsTextStyles.sectionTitle),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: WsTextStyles.bodySmall.copyWith(
                      color: WsColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          Semantics(
            identifier: closeIdentifier,
            child: IconButton(
              tooltip: 'Fechar',
              onPressed: onClose,
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    );
  }
}

class _WsDialogFooter extends StatelessWidget {
  final WsDialogAction? primaryAction;
  final WsDialogAction? secondaryAction;

  const _WsDialogFooter({
    required this.primaryAction,
    required this.secondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = secondaryAction;
    final primary = primaryAction;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: WsSpacing.xl,
        vertical: WsSpacing.lg,
      ),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: WsSpacing.sm,
        runSpacing: WsSpacing.sm,
        children: [
          if (secondary != null)
            Semantics(
              identifier: secondary.semanticsIdentifier,
              child: secondary.icon == null
                  ? OutlinedButton(
                      onPressed: secondary.onPressed,
                      child: Text(secondary.label),
                    )
                  : OutlinedButton.icon(
                      onPressed: secondary.onPressed,
                      icon: Icon(secondary.icon, size: 18),
                      label: Text(secondary.label),
                    ),
            ),
          if (primary != null) _PrimaryButton(action: primary),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final WsDialogAction action;

  const _PrimaryButton({required this.action});

  @override
  Widget build(BuildContext context) {
    final style = action.destructive
        ? FilledButton.styleFrom(backgroundColor: WsColors.danger)
        : null;

    return Semantics(
      identifier: action.semanticsIdentifier,
      child: action.icon == null
          ? FilledButton(
              style: style,
              onPressed: action.onPressed,
              child: Text(action.label),
            )
          : FilledButton.icon(
              style: style,
              onPressed: action.onPressed,
              icon: Icon(action.icon, size: 18),
              label: Text(action.label),
            ),
    );
  }
}
