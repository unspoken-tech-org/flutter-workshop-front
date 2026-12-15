import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Indicador dos três passos da Nova OS no padrão do Stitch.
///
/// No desktop (`>= 800px`) mantém os cartões com pílulas e os rótulos
/// "PASSO N" + nome do passo. No mobile (`< 800px`) é uma faixa branca de uma
/// única linha (`Cliente › Aparelho › Dados da OS`), com os passos concluídos
/// marcados por ✓ e todos os passos acessíveis tocáveis.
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
    final isMobile = MediaQuery.sizeOf(context).width < 800;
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

    if (isMobile) {
      return Container(
        decoration: const BoxDecoration(
          color: WsColors.surface,
          border: Border(bottom: BorderSide(color: WsColors.border)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  spacing: 4,
                  children: [
                    _MobileStepItem(item: items[0]),
                    const _StepChevron(),
                    _MobileStepItem(item: items[1]),
                    const _StepChevron(),
                    _MobileStepItem(item: items[2]),
                  ],
                ),
              ),
            );
          },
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

class _StepChevron extends StatelessWidget {
  const _StepChevron();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Text(
        '›',
        style: WsTextStyles.bodyMd.copyWith(
          color: WsColors.textMuted,
          height: 1,
        ),
      ),
    );
  }
}

/// Passo da faixa compacta (mobile): pílula de 20px com número/✓ + rótulo.
class _MobileStepItem extends StatelessWidget {
  final _StepItem item;

  const _MobileStepItem({required this.item});

  @override
  Widget build(BuildContext context) {
    final isActive = item.isActive;
    final isDone = item.isCompleted;
    final badgeBackground = isActive
        ? WsColors.primary
        : isDone
        ? WsColors.primaryTint
        : WsColors.surfaceContainerLow;
    final badgeForeground = isActive
        ? WsColors.onPrimary
        : isDone
        ? WsColors.primary
        : WsColors.textMuted;
    final labelColor = isActive
        ? WsColors.textPrimary
        : isDone
        ? WsColors.primary
        : WsColors.textMuted;
    final labelWeight = isActive ? FontWeight.w600 : FontWeight.w500;

    return Semantics(
      identifier: item.semanticsId,
      button: true,
      enabled: item.enabled,
      selected: isActive,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          mouseCursor: item.enabled
              ? SystemMouseCursors.click
              : MouseCursor.defer,
          onTap: item.enabled ? item.onTap : null,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBackground,
                    shape: BoxShape.circle,
                    border: isActive || isDone
                        ? null
                        : Border.all(color: WsColors.border),
                  ),
                  child: isDone
                      ? Icon(Symbols.check, size: 14, color: badgeForeground)
                      : Text(
                          '${item.stepNumber}',
                          style: WsTextStyles.labelMd.copyWith(
                            fontFamily: WsFonts.mono,
                            fontSize: 11,
                            height: 1,
                            color: badgeForeground,
                          ),
                        ),
                ),
                Text(
                  item.title,
                  maxLines: 1,
                  style: WsTextStyles.labelMd.copyWith(
                    color: labelColor,
                    fontWeight: labelWeight,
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
          mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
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
