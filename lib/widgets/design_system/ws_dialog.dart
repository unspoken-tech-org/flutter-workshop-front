import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';

/// Padding lateral padrão dos modais do padrão visual Onda 2.
const double _dialogSidePadding = 20;

/// Padding interno padrão dos blocos de apoio ([WsDialogCallout]).
const EdgeInsetsGeometry _calloutPadding = EdgeInsets.all(16);

/// Tom semântico de um [WsDialog].
///
/// Define automaticamente as cores do badge circular do header e do botão
/// primário, mantendo todos os modais do app com a mesma leitura de estado.
enum WsDialogTone {
  primary,
  success,
  warning,
  danger;

  Color get iconBackground => switch (this) {
    WsDialogTone.primary => WsColors.primaryTint,
    WsDialogTone.success => WsColors.successTint,
    WsDialogTone.warning => WsColors.warningTint,
    WsDialogTone.danger => WsColors.dangerTint,
  };

  Color get iconForeground => switch (this) {
    WsDialogTone.primary => WsColors.primary,
    WsDialogTone.success => WsColors.successText,
    WsDialogTone.warning => WsColors.warningText,
    WsDialogTone.danger => WsColors.dangerText,
  };

  Color get primaryButtonBackground => switch (this) {
    WsDialogTone.primary => WsColors.primary,
    WsDialogTone.success => WsColors.secondaryDark,
    WsDialogTone.warning => WsColors.warningText,
    WsDialogTone.danger => WsColors.danger,
  };

  Color get primaryButtonForeground => switch (this) {
    WsDialogTone.primary => WsColors.onPrimary,
    WsDialogTone.success => WsColors.onPrimary,
    WsDialogTone.warning => WsColors.onPrimary,
    WsDialogTone.danger => WsColors.onPrimary,
  };

  /// Fundo de [WsDialogCallout] com o tom.
  Color get calloutBackground => switch (this) {
    WsDialogTone.primary => WsColors.primaryTint,
    WsDialogTone.success => WsColors.successTint,
    WsDialogTone.warning => WsColors.warningTint,
    WsDialogTone.danger => WsColors.dangerTint,
  };

  /// Borda de [WsDialogCallout] com o tom.
  Color get calloutBorder => switch (this) {
    WsDialogTone.primary => WsColors.primaryBorder,
    WsDialogTone.success => WsColors.warrantyBorder,
    WsDialogTone.warning => WsColors.warningBorder,
    WsDialogTone.danger => WsColors.dangerBorder,
  };
}

/// Larguras canônicas de modal do Design System.
enum WsDialogSize {
  sm(480),
  md(520),
  lg(660);

  const WsDialogSize(this.maxWidth);

  final double maxWidth;
}

/// Botão do rodapé de um [WsDialog].
class WsDialogAction {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String semanticsIdentifier;

  /// Pinta a ação primária com [WsColors.danger] (ex.: excluir, unificar).
  ///
  /// Mantido por compatibilidade; o tom do diálogo ([WsDialog.tone]) já
  /// resolve as cores padrão.
  final bool destructive;

  /// Submit assíncrono em andamento: exibe indicador no botão primário e
  /// desabilita todas as ações do rodapé.
  final bool isLoading;

  const WsDialogAction({
    required this.label,
    required this.onPressed,
    required this.semanticsIdentifier,
    this.icon,
    this.destructive = false,
    this.isLoading = false,
  });
}

/// Container padrão de modal do Design System.
///
/// Header com badge circular, título, subtítulo e botão fechar; corpo rolável
/// com espaçamento limpo (sem divisores) e rodapé com a ação secundária
/// (`OutlinedButton`) e a primária (`FilledButton`).
///
/// O fechar usa o identificador `<semanticsPrefix>.close` e, sem [onClose],
/// apenas fecha o diálogo.
class WsDialog extends StatelessWidget {
  /// Largura máxima do modal padrão (`WsDialogSize.md`).
  static const double defaultMaxWidth = 520;

  /// Largura do modal largo legado; prefira [WsDialogSize.lg].
  static const double wideMaxWidth = 580;

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget body;
  final WsDialogAction? primaryAction;
  final WsDialogAction? secondaryAction;
  final String semanticsPrefix;
  final VoidCallback? onClose;
  final WsDialogTone tone;
  final WsDialogSize size;

  /// Sobrepõe [size] quando informado (compatibilidade com modais legados).
  final double? maxWidth;

  /// Exibe o botão de fechar do header.
  final bool showClose;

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
    this.tone = WsDialogTone.primary,
    this.size = WsDialogSize.md,
    this.maxWidth,
    this.showClose = true,
  });

  @override
  Widget build(BuildContext context) {
    final hasFooter = primaryAction != null || secondaryAction != null;
    final isLoading =
        (primaryAction?.isLoading ?? false) ||
        (secondaryAction?.isLoading ?? false);

    final closeAction = isLoading
        ? null
        : (onClose ?? () => Navigator.of(context).maybePop());

    return Dialog(
      backgroundColor: WsColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      insetPadding: const EdgeInsets.all(WsSpacing.lg),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(WsRadius.lg)),
        side: BorderSide(color: WsColors.border),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth ?? size.maxWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _WsDialogHeader(
              title: title,
              subtitle: subtitle,
              icon: icon,
              tone: tone,
              closeIdentifier: '$semanticsPrefix.close',
              onClose: closeAction,
              showClose: showClose,
            ),
            Flexible(
              child: KeyboardRevealScrollView(
                padding: EdgeInsets.fromLTRB(
                  _dialogSidePadding,
                  0,
                  _dialogSidePadding,
                  hasFooter ? 0 : _dialogSidePadding,
                ),
                child: body,
              ),
            ),
            if (hasFooter)
              _WsDialogFooter(
                tone: tone,
                primaryAction: primaryAction,
                secondaryAction: secondaryAction,
                enabled: !isLoading,
              ),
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
  final WsDialogTone tone;
  final String closeIdentifier;
  final VoidCallback? onClose;
  final bool showClose;

  const _WsDialogHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tone,
    required this.closeIdentifier,
    required this.onClose,
    required this.showClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        _dialogSidePadding,
        _dialogSidePadding,
        showClose ? WsSpacing.md : _dialogSidePadding,
        WsSpacing.lg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          if (icon != null)
            CircleAvatar(
              radius: 20,
              backgroundColor: tone.iconBackground,
              foregroundColor: tone.iconForeground,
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
                  child: Text(
                    title,
                    style: WsTextStyles.headlineMd.copyWith(
                      color: WsColors.textPrimary,
                    ),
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
          if (showClose)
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
  final WsDialogTone tone;
  final WsDialogAction? primaryAction;
  final WsDialogAction? secondaryAction;
  final bool enabled;

  const _WsDialogFooter({
    required this.tone,
    required this.primaryAction,
    required this.secondaryAction,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = secondaryAction;
    final primary = primaryAction;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _dialogSidePadding,
        WsSpacing.lg,
        _dialogSidePadding,
        _dialogSidePadding,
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
                      onPressed: enabled ? secondary.onPressed : null,
                      child: Text(secondary.label),
                    )
                  : OutlinedButton.icon(
                      onPressed: enabled ? secondary.onPressed : null,
                      icon: Icon(secondary.icon, size: 18),
                      label: Text(secondary.label),
                    ),
            ),
          if (primary != null) _PrimaryButton(action: primary, tone: tone),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final WsDialogAction action;
  final WsDialogTone tone;

  const _PrimaryButton({required this.action, required this.tone});

  @override
  Widget build(BuildContext context) {
    final background = action.destructive
        ? WsColors.danger
        : tone.primaryButtonBackground;
    final hoverBackground = action.destructive
        ? WsColors.dangerText
        : tone == WsDialogTone.primary
        ? WsColors.primaryDark
        : background;
    final style =
        FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: action.destructive
              ? WsColors.onPrimary
              : tone.primaryButtonForeground,
          minimumSize: const Size(0, 40),
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return background.withValues(alpha: 0.5);
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.focused)) {
              return hoverBackground;
            }
            return background;
          }),
        );
    final onPressed = action.isLoading ? null : action.onPressed;

    return Semantics(
      identifier: action.semanticsIdentifier,
      child: action.icon == null
          ? FilledButton(
              style: style,
              onPressed: onPressed,
              child: _ButtonContent(action: action),
            )
          : FilledButton.icon(
              style: style,
              onPressed: onPressed,
              icon: action.isLoading
                  ? const _ButtonProgress()
                  : Icon(action.icon, size: 18),
              label: Text(action.label),
            ),
    );
  }
}

class _ButtonContent extends StatelessWidget {
  final WsDialogAction action;

  const _ButtonContent({required this.action});

  @override
  Widget build(BuildContext context) {
    if (!action.isLoading) return Text(action.label);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: WsSpacing.sm,
      children: [const _ButtonProgress(), Text(action.label)],
    );
  }
}

class _ButtonProgress extends StatelessWidget {
  const _ButtonProgress();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation(WsColors.onPrimary),
      ),
    );
  }
}

/// Bloco de apoio dentro de um [WsDialog] (resumos, avisos, listas).
///
/// Por padrão usa [WsColors.surfaceSubtle] com borda [WsColors.border]; com
/// [tone] assume o fundo/borda suaves do tom (ex.: aviso em amarelo).
class WsDialogCallout extends StatelessWidget {
  final Widget child;
  final WsDialogTone? tone;
  final IconData? icon;
  final EdgeInsetsGeometry padding;

  const WsDialogCallout({
    super.key,
    required this.child,
    this.tone,
    this.icon,
    this.padding = _calloutPadding,
  });

  @override
  Widget build(BuildContext context) {
    final tone = this.tone;
    final content = icon == null
        ? child
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WsSpacing.sm,
            children: [
              Icon(
                icon,
                size: 20,
                color: tone?.iconForeground ?? WsColors.textSecondary,
              ),
              Expanded(child: child),
            ],
          );

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: tone?.calloutBackground ?? WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: tone?.calloutBorder ?? WsColors.border),
      ),
      child: content,
    );
  }
}

/// Item rótulo/valor de um [WsDialogSummaryList].
class WsDialogSummaryItem {
  final String label;
  final String value;

  const WsDialogSummaryItem({required this.label, required this.value});
}

/// Resumo estruturado rótulo/valor dentro de um [WsDialogCallout].
class WsDialogSummaryList extends StatelessWidget {
  final List<WsDialogSummaryItem> items;
  final String? semanticsIdentifier;

  const WsDialogSummaryList({
    super.key,
    required this.items,
    this.semanticsIdentifier,
  });

  @override
  Widget build(BuildContext context) {
    final list = WsDialogCallout(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.md,
        children: [for (final item in items) _WsDialogSummaryRow(item: item)],
      ),
    );

    final identifier = semanticsIdentifier;
    if (identifier == null) return list;
    return Semantics(container: true, identifier: identifier, child: list);
  }
}

class _WsDialogSummaryRow extends StatelessWidget {
  static const double _labelWidth = 136;

  final WsDialogSummaryItem item;

  const _WsDialogSummaryRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.lg,
      children: [
        SizedBox(
          width: _labelWidth,
          child: Text(
            item.label,
            style: WsTextStyles.bodySmall.copyWith(
              color: WsColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            item.value,
            style: WsTextStyles.bodySmall.copyWith(
              color: WsColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
