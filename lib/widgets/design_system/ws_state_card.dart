import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';

/// Card de estado de lista (vazio ou erro): ícone circular, título, mensagem
/// e ação.
class WsStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget action;
  final bool compact;

  const WsStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return WsCard(
      padding: compact
          ? const EdgeInsets.all(24)
          : const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 44 : 48,
              height: compact ? 44 : 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: WsColors.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(color: WsColors.border),
              ),
              child: Icon(icon, size: 24, color: WsColors.textSecondary),
            ),
            const SizedBox(height: WsSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
            ),
            const SizedBox(height: WsSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
            ),
            const SizedBox(height: WsSpacing.md),
            action,
          ],
        ),
      ),
    );
  }
}
