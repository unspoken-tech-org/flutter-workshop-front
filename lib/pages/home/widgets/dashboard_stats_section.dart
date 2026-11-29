import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';

class _StatItem {
  const _StatItem({
    required this.id,
    required this.title,
    required this.count,
    required this.lastMonth,
    required this.color,
    required this.query,
    this.subtitle,
  });

  final String id;
  final String title;
  final int count;
  final int lastMonth;
  final Color color;
  final ServiceOrderQuery query;
  final String? subtitle;
}

/// Estatísticas de OS da Home (D-16, variação E2): três cards por grupo
/// (Atenção, Em aberto e Encerradas). Cada indicador abre a listagem filtrada.
class DashboardStatsSection extends StatelessWidget {
  final DeviceStatistics statistics;
  final void Function(ServiceOrderQuery query) onStatTap;

  const DashboardStatsSection({
    super.key,
    required this.statistics,
    required this.onStatTap,
  });

  @override
  Widget build(BuildContext context) {
    final attention = [
      _StatItem(
        id: 'urgent',
        title: 'Urgentes',
        count: statistics.urgente.total,
        lastMonth: statistics.urgente.lastMonth,
        color: WsColors.danger,
        query: const ServiceOrderQuery(urgency: true, size: 12),
      ),
      _StatItem(
        id: 'revision',
        title: 'Em revisão',
        count: statistics.revisao.total,
        lastMonth: statistics.revisao.lastMonth,
        color: WsColors.primary,
        subtitle: 'Apenas OS abertas',
        query: const ServiceOrderQuery(revision: true, size: 12),
      ),
    ];

    final open = [
      _StatItem(
        id: 'new',
        title: 'Novas',
        count: statistics.novo.total,
        lastMonth: statistics.novo.lastMonth,
        color: WsColors.success,
        query: const ServiceOrderQuery(
          status: [StatusEnum.newDevice],
          size: 12,
        ),
      ),
      _StatItem(
        id: 'inProgress',
        title: 'Em andamento',
        count: statistics.emAndamento.total,
        lastMonth: statistics.emAndamento.lastMonth,
        color: WsColors.info,
        query: const ServiceOrderQuery(
          status: [StatusEnum.inProgress],
          size: 12,
        ),
      ),
      _StatItem(
        id: 'waiting',
        title: 'Aguardando',
        count: statistics.aguardando.total,
        lastMonth: statistics.aguardando.lastMonth,
        color: WsColors.warning,
        query: const ServiceOrderQuery(
          status: [StatusEnum.waitingApproval],
          size: 12,
        ),
      ),
      _StatItem(
        id: 'ready',
        title: 'Prontas',
        count: statistics.pronto.total,
        lastMonth: statistics.pronto.lastMonth,
        color: WsColors.secondaryDark,
        query: const ServiceOrderQuery(status: [StatusEnum.ready], size: 12),
      ),
    ];

    final closed = [
      _StatItem(
        id: 'delivered',
        title: 'Entregues',
        count: statistics.entregue.total,
        lastMonth: statistics.entregue.lastMonth,
        color: WsColors.secondaryDark,
        query: const ServiceOrderQuery(
          status: [StatusEnum.delivered],
          size: 12,
        ),
      ),
      _StatItem(
        id: 'disposed',
        title: 'Descartadas',
        count: statistics.descartado.total,
        lastMonth: statistics.descartado.lastMonth,
        color: WsColors.danger,
        query: const ServiceOrderQuery(status: [StatusEnum.disposed], size: 12),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.md,
      children: [
        const Text('Ordens de serviço', style: WsTextStyles.sectionTitle),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
            final cards = [
              _GroupCard(
                title: 'Precisam de atenção',
                icon: Icons.priority_high_rounded,
                items: attention,
                onTap: onStatTap,
              ),
              _GroupCard(
                title: 'Em aberto',
                icon: Icons.build_outlined,
                items: open,
                onTap: onStatTap,
              ),
              _GroupCard(
                title: 'Encerradas',
                icon: Icons.task_alt,
                items: closed,
                onTap: onStatTap,
              ),
            ];
            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: WsSpacing.md,
                children: [for (final c in cards) Expanded(child: c)],
              );
            }
            return Column(spacing: WsSpacing.md, children: cards);
          },
        ),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<_StatItem> items;
  final void Function(ServiceOrderQuery query) onTap;

  const _GroupCard({
    required this.title,
    required this.icon,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.sm,
        children: [
          Row(
            spacing: WsSpacing.sm,
            children: [
              Icon(icon, size: 18, color: WsColors.textSecondary),
              Text(title, style: WsTextStyles.h5),
            ],
          ),
          const Divider(height: 1, color: WsColors.border),
          for (final item in items)
            Semantics(
              identifier: 'home.stat.${item.id}',
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(WsRadius.sm),
                onTap: () => onTap(item.query),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: item.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title, style: WsTextStyles.body2),
                            Text(
                              item.subtitle ?? '+${item.lastMonth} este mês',
                              style: WsTextStyles.caption.copyWith(
                                color: item.subtitle != null
                                    ? WsColors.primaryDark
                                    : WsColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${item.count}',
                        style: WsTextStyles.h4.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.chevron_right,
                        size: 16,
                        color: WsColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
