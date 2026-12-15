import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Indicador dos três passos da Nova OS no padrão do Stitch: pílulas com
/// número/✓ e os rótulos "Passo N" + nome do passo. Abaixo de 640 px as
/// pílulas empilham, mantendo a mesma navegação por passo.
class StepIndicatorBar extends StatelessWidget {
  final int currentStep;
  final bool canAccessStep2;
  final bool canAccessStep3;
  final void Function(int step) onStepTap;

  const StepIndicatorBar({
    super.key,
    required this.currentStep,
    required this.canAccessStep2,
    required this.canAccessStep3,
    required this.onStepTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 640;
    final items = [
      _StepItem(
        stepNumber: 1,
        title: 'Cliente',
        isActive: currentStep == 1,
        isCompleted: currentStep > 1,
        enabled: true,
        semanticsId: 'newOrder.step1',
        onTap: () => onStepTap(1),
      ),
      _StepItem(
        stepNumber: 2,
        title: 'Aparelho',
        isActive: currentStep == 2,
        isCompleted: currentStep > 2,
        enabled: canAccessStep2,
        semanticsId: 'newOrder.step2',
        onTap: () => onStepTap(2),
      ),
      _StepItem(
        stepNumber: 3,
        title: 'Dados da OS',
        isActive: currentStep == 3,
        isCompleted: false,
        enabled: canAccessStep3,
        semanticsId: 'newOrder.step3',
        onTap: () => onStepTap(3),
      ),
    ];

    if (isCompact) {
      return WsCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                const Icon(
                  Symbols.chevron_right,
                  size: 16,
                  color: WsColors.textMuted,
                ),
              Expanded(child: _CompactStepItem(item: items[i])),
            ],
          ],
        ),
      );
    }

    return WsCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: items[i]),
          ],
        ],
      ),
    );
  }
}

/// Versão de uma linha (mobile) do indicador: número/✓ + nome do passo.
class _CompactStepItem extends StatelessWidget {
  final _StepItem item;

  const _CompactStepItem({required this.item});

  @override
  Widget build(BuildContext context) {
    final isActive = item.isActive;
    final isDone = item.isCompleted;
    final badgeBackground = isActive
        ? WsColors.primary
        : isDone
        ? WsColors.successTint
        : WsColors.surfaceContainerLow;
    final badgeForeground = isActive
        ? WsColors.onPrimary
        : isDone
        ? WsColors.success
        : WsColors.textMuted;
    final foreground = isActive
        ? WsColors.primary
        : isDone
        ? WsColors.textPrimary
        : WsColors.textMuted;

    return Semantics(
      identifier: item.semanticsId,
      button: true,
      enabled: item.enabled,
      selected: isActive,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: item.enabled ? item.onTap : null,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
            decoration: BoxDecoration(
              color: isActive ? WsColors.primaryTint : Colors.transparent,
              borderRadius: BorderRadius.circular(WsRadius.sm),
            ),
            child: Row(
              spacing: 5,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBackground,
                    shape: BoxShape.circle,
                    border: isActive
                        ? null
                        : Border.all(color: WsColors.border),
                  ),
                  child: isDone
                      ? Icon(Symbols.check, size: 14, color: badgeForeground)
                      : Text(
                          '${item.stepNumber}',
                          style: WsTextStyles.labelMd.copyWith(
                            fontFamily: WsFonts.mono,
                            color: badgeForeground,
                          ),
                        ),
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      item.title,
                      maxLines: 1,
                      style: WsTextStyles.labelMd.copyWith(color: foreground),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  final int stepNumber;
  final String title;
  final bool isActive;
  final bool isCompleted;
  final bool enabled;
  final String semanticsId;
  final VoidCallback onTap;

  const _StepItem({
    required this.stepNumber,
    required this.title,
    required this.isActive,
    required this.isCompleted,
    required this.enabled,
    required this.semanticsId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Color borderColor;
    final Color badgeBackground;
    final Color badgeForeground;
    final Color badgeBorder;
    final Color titleColor;

    if (isActive) {
      background = WsColors.primaryTint;
      borderColor = WsColors.primary.withValues(alpha: 0.30);
      badgeBackground = WsColors.primary;
      badgeForeground = WsColors.onPrimary;
      badgeBorder = WsColors.primary;
      titleColor = WsColors.primary;
    } else if (isCompleted) {
      background = WsColors.surface;
      borderColor = WsColors.border;
      badgeBackground = WsColors.successTint;
      badgeForeground = WsColors.success;
      badgeBorder = WsColors.border;
      titleColor = WsColors.textPrimary;
    } else {
      background = WsColors.surface;
      borderColor = WsColors.border;
      badgeBackground = WsColors.surfaceContainerLow;
      badgeForeground = WsColors.textSecondary;
      badgeBorder = WsColors.border;
      titleColor = enabled ? WsColors.textSecondary : WsColors.textMuted;
    }

    final content = Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: borderColor),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeBackground,
              shape: BoxShape.circle,
              border: isActive ? null : Border.all(color: badgeBorder),
            ),
            child: isCompleted
                ? Icon(Symbols.check, size: 16, color: badgeForeground)
                : Text(
                    '$stepNumber',
                    style: WsTextStyles.labelMd.copyWith(
                      fontFamily: WsFonts.mono,
                      color: badgeForeground,
                    ),
                  ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PASSO $stepNumber',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.labelMd.copyWith(
                    letterSpacing: 0.3,
                    color: isActive ? WsColors.primary : WsColors.textMuted,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.titleSm.copyWith(color: titleColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Semantics(
      identifier: semanticsId,
      button: true,
      enabled: enabled,
      selected: isActive,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          hoverColor: isActive ? Colors.transparent : WsColors.surfaceSubtle,
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: content,
        ),
      ),
    );
  }
}
