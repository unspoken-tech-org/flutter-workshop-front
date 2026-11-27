import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';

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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WsColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 540;
          final items = [
            _StepItem(
              stepNumber: 1,
              title: 'Cliente',
              isActive: currentStep == 1,
              isCompleted: currentStep > 1,
              enabled: true,
              semanticsId: 'proto.newOrder.step1',
              onTap: () => onStepTap(1),
            ),
            _StepItem(
              stepNumber: 2,
              title: 'Aparelho',
              isActive: currentStep == 2,
              isCompleted: currentStep > 2,
              enabled: canAccessStep2,
              semanticsId: 'proto.newOrder.step2',
              onTap: () => onStepTap(2),
            ),
            _StepItem(
              stepNumber: 3,
              title: 'Dados da OS',
              isActive: currentStep == 3,
              isCompleted: false,
              enabled: canAccessStep3,
              semanticsId: 'proto.newOrder.step3',
              onTap: () => onStepTap(3),
            ),
          ];

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: items,
            );
          }

          return Row(
            children: [
              Expanded(child: items[0]),
              const Icon(Icons.chevron_right, color: WsColors.textMuted),
              Expanded(child: items[1]),
              const Icon(Icons.chevron_right, color: WsColors.textMuted),
              Expanded(child: items[2]),
            ],
          );
        },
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
    final Color badgeBg;
    final Color badgeFg;
    if (isActive) {
      badgeBg = WsColors.primary;
      badgeFg = Colors.white;
    } else if (isCompleted) {
      badgeBg = Colors.green.shade600;
      badgeFg = Colors.white;
    } else {
      badgeBg = WsColors.border;
      badgeFg = WsColors.textSecondary;
    }

    return Semantics(
      identifier: semanticsId,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            spacing: 10,
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: badgeBg,
                child: isCompleted
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text(
                        '$stepNumber',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: badgeFg,
                        ),
                      ),
              ),
              Flexible(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: enabled ? Colors.black87 : WsColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
