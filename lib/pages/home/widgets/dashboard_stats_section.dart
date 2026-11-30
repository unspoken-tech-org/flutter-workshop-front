import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';

/// Estatísticas de OS da Home (D-16, variação E2): título de seção e três
/// cards por grupo. Cada indicador abre a listagem de OS já filtrada.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.md,
      children: [
        const Text('Ordens de serviço', style: WsTextStyles.sectionTitle),
        _StatsGrouped(
          stats: _Stat.fromStatistics(statistics),
          onTap: (stat) => onStatTap(stat.query),
        ),
      ],
    );
  }
}

/// Linha "+N este mês" ou o aviso do Em revisão.
class _StatFootnote extends StatelessWidget {
  final _Stat stat;

  const _StatFootnote({required this.stat});

  @override
  Widget build(BuildContext context) {
    final subtitle = stat.subtitle;
    final text = subtitle ?? '+${stat.change} este mês';
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: WsTextStyles.caption.copyWith(
        color: subtitle != null ? WsColors.primaryDark : WsColors.textSecondary,
        fontWeight: subtitle != null ? FontWeight.w600 : null,
      ),
    );
  }
}

/// Envolve em Tooltip quando a estatística tem explicação.
class _MaybeTooltip extends StatelessWidget {
  final String? message;
  final Widget child;

  const _MaybeTooltip({required this.message, required this.child});

  @override
  Widget build(BuildContext context) {
    final text = message;
    if (text == null) return child;
    return Tooltip(message: text, child: child);
  }
}

/// Três cards por grupo (D-16, variação E2) — Atenção, Em aberto (com barra de distribuição)
/// e Encerradas no mês.
class _StatsGrouped extends StatelessWidget {
  final List<_Stat> stats;
  final void Function(_Stat stat) onTap;

  const _StatsGrouped({required this.stats, required this.onTap});

  List<_Stat> _of(_StatGroup group) =>
      stats.where((s) => s.group == group).toList();

  @override
  Widget build(BuildContext context) {
    final attention = _GroupCard(
      title: 'Precisam de atenção',
      icon: Icons.priority_high_rounded,
      stats: _of(_StatGroup.attention),
      onTap: onTap,
    );
    final open = _GroupCard(
      title: 'Em aberto',
      icon: Icons.build_outlined,
      stats: _of(_StatGroup.open),
      onTap: onTap,
      showDistribution: true,
    );
    final closed = _GroupCard(
      title: 'Encerradas',
      icon: Icons.task_alt,
      stats: _of(_StatGroup.closed),
      onTap: onTap,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 820) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.md,
            children: [open, attention, closed],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.md,
            children: [
              Expanded(flex: 2, child: attention),
              Expanded(flex: 4, child: open),
              Expanded(flex: 2, child: closed),
            ],
          ),
        );
      },
    );
  }
}

class _GroupCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<_Stat> stats;
  final void Function(_Stat stat) onTap;
  final bool showDistribution;

  const _GroupCard({
    required this.title,
    required this.icon,
    required this.stats,
    required this.onTap,
    this.showDistribution = false,
  });

  @override
  Widget build(BuildContext context) {
    final total = stats.fold<int>(0, (sum, s) => sum + s.value);
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.md,
        children: [
          Row(
            spacing: WsSpacing.sm,
            children: [
              Icon(icon, size: 18, color: WsColors.textSecondary),
              Expanded(child: Text(title, style: WsTextStyles.cardTitle)),
              if (showDistribution)
                Text(
                  '$total OS',
                  style: WsTextStyles.body2.copyWith(
                    color: WsColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (showDistribution) _DistributionBar(stats: stats, total: total),
          Wrap(
            spacing: WsSpacing.sm,
            runSpacing: WsSpacing.sm,
            children: [
              for (final stat in stats)
                _MaybeTooltip(
                  message: stat.tooltip,
                  child: _GroupMetric(stat: stat, onTap: () => onTap(stat)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DistributionBar extends StatelessWidget {
  final List<_Stat> stats;
  final int total;

  const _DistributionBar({required this.stats, required this.total});

  @override
  Widget build(BuildContext context) {
    if (total == 0) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Row(
          spacing: 2,
          children: [
            for (final stat in stats)
              if (stat.value > 0)
                Expanded(
                  flex: stat.value,
                  child: ColoredBox(color: stat.iconColor),
                ),
          ],
        ),
      ),
    );
  }
}

class _GroupMetric extends StatelessWidget {
  final _Stat stat;
  final VoidCallback onTap;

  const _GroupMetric({required this.stat, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: stat.semanticsIdentifier,
      button: true,
      child: Material(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.md),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 132),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: stat.iconColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(
                      stat.title,
                      style: WsTextStyles.caption.copyWith(
                        color: WsColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${stat.value}',
                  style: WsTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
                ),
                _StatFootnote(stat: stat),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _StatGroup { attention, open, closed }

class _Stat {
  final String id;
  final String title;
  final int value;
  final int change;
  final Color iconColor;
  final ServiceOrderQuery query;
  final String? subtitle;
  final String? tooltip;
  final _StatGroup group;

  const _Stat({
    required this.id,
    required this.title,
    required this.value,
    required this.change,
    required this.iconColor,
    required this.query,
    this.subtitle,
    this.tooltip,
    this.group = _StatGroup.open,
  });

  String get semanticsIdentifier => 'home.stat.$id';

  static _Stat _status(
    String id,
    String title,
    StatisticsCount count,
    Color color,
    StatusEnum status, {
    _StatGroup group = _StatGroup.open,
  }) => _Stat(
    id: id,
    title: title,
    value: count.total,
    change: count.lastMonth,
    iconColor: color,
    group: group,
    query: ServiceOrderQuery(status: [status], size: 12),
  );

  static List<_Stat> fromStatistics(DeviceStatistics s) => [
    _Stat(
      id: 'revision',
      title: 'Em revisão',
      value: s.revisao.total,
      change: s.revisao.lastMonth,
      iconColor: WsColors.primary,
      group: _StatGroup.attention,
      subtitle: 'Apenas OS em aberto',
      tooltip:
          'Conta somente OS em revisão ainda abertas (exclui Entregues e Descartadas).',
      query: ServiceOrderQuery(
        revision: true,
        status: StatusEnum.openValues,
        size: 12,
      ),
    ),
    _Stat(
      id: 'urgent',
      title: 'Urgentes',
      value: s.urgente.total,
      change: s.urgente.lastMonth,
      iconColor: WsColors.danger,
      group: _StatGroup.attention,
      query: const ServiceOrderQuery(urgency: true, size: 12),
    ),
    _status('new', 'Novo', s.novo, WsColors.success, StatusEnum.newDevice),
    _status(
      'inProgress',
      'Em Andamento',
      s.emAndamento,
      WsColors.info,
      StatusEnum.inProgress,
    ),
    _status(
      'waiting',
      'Aguardando aprovação',
      s.aguardando,
      WsColors.warning,
      StatusEnum.waitingApproval,
    ),
    _status(
      'ready',
      'Prontos para entrega',
      s.pronto,
      WsColors.success,
      StatusEnum.ready,
    ),
    _status(
      'delivered',
      'Entregues',
      s.entregue,
      WsColors.success,
      StatusEnum.delivered,
      group: _StatGroup.closed,
    ),
    _status(
      'disposed',
      'Descartados',
      s.descartado,
      WsColors.danger,
      StatusEnum.disposed,
      group: _StatGroup.closed,
    ),
  ];
}
