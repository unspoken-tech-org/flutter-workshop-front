import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';

/// Linha de uma timeline vertical: data/hora à esquerda, ponto + trilho no
/// meio e o conteúdo (card) à direita. Usada nas abas Contatos e Histórico do
/// Aparelho da OS.
class WsTimelineRow extends StatelessWidget {
  final DateTime date;
  final Color dotColor;
  final bool isLast;
  final Widget child;

  const WsTimelineRow({
    super.key,
    required this.date,
    required this.dotColor,
    required this.isLast,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          SizedBox(
            width: 84,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Align(
                alignment: Alignment.topRight,
                child: WsTimelineDateLabel(date: date),
              ),
            ),
          ),
          SizedBox(
            width: 16,
            child: Column(
              children: [
                const SizedBox(height: 18),
                _TimelineDot(color: dotColor),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: WsColors.border,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Data (dd/MM/yyyy) sobre a hora (HH:mm), alinhadas à direita.
class WsTimelineDateLabel extends StatelessWidget {
  final DateTime date;

  const WsTimelineDateLabel({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 2,
      children: [
        Text(
          date.formatDate(),
          style: WsTextStyles.labelMd.copyWith(
            fontFamily: WsFonts.mono,
            fontWeight: FontWeight.w600,
            color: WsColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          date.formatTime(),
          style: WsTextStyles.labelMd.copyWith(
            fontFamily: WsFonts.mono,
            fontWeight: FontWeight.w400,
            color: WsColors.textMuted,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _TimelineDot extends StatelessWidget {
  final Color color;

  const _TimelineDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: WsColors.surfaceSubtle,
        shape: BoxShape.circle,
      ),
      child: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
