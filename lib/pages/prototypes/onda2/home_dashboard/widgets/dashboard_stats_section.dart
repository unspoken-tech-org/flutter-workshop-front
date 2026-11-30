import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/home_dashboard_mock_data.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';

class DashboardStatsSection extends StatelessWidget {
  final List<ProtoDashboardStat> stats;
  final void Function(ProtoDashboardStat stat) onStatTap;

  const DashboardStatsSection({
    super.key,
    required this.stats,
    required this.onStatTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        spacing: 16,
        children: [
          const Row(
            spacing: 8,
            children: [
              Icon(Icons.analytics_outlined, size: 24),
              Expanded(
                child: Text(
                  'Estatísticas de OS',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: stats
                .map(
                  (stat) => _DashboardStatCard(
                    stat: stat,
                    onPressed: () => onStatTap(stat),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _DashboardStatCard extends StatelessWidget {
  final ProtoDashboardStat stat;
  final VoidCallback onPressed;

  const _DashboardStatCard({required this.stat, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final card = Semantics(
      identifier: stat.semanticsIdentifier,
      container: true,
      child: SizedBox(
        width: 260,
        height: 150,
        child: HoverableCard(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        stat.title,
                        style: const TextStyle(
                          fontSize: 14,
                          color: WsColors.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: stat.backgroundIconColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        stat.iconData,
                        size: 24,
                        color: stat.iconColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  stat.value.toString(),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (stat.subtitle != null)
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        size: 13,
                        color: WsColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          stat.subtitle!,
                          style: WsTextStyles.caption.copyWith(
                            color: WsColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      const Icon(
                        Icons.trending_up,
                        size: 12,
                        color: WsColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '+${stat.change} este mês',
                          style: const TextStyle(
                            fontSize: 12,
                            color: WsColors.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (stat.tooltip != null) {
      return Tooltip(message: stat.tooltip!, child: card);
    }
    return card;
  }
}
