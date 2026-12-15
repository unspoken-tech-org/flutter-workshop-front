import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_status_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Quatro indicadores da Home (Stitch: "Em aberto", "Precisam de atenção",
/// "Prontos para entrega" e "Encerradas em 30 dias").
class DashboardStatsSection extends StatelessWidget {
  final DeviceStatistics statistics;

  /// Total de "Precisam de atenção" já descontada a interseção urgente+revisão
  /// (`HomeDashboardController.attentionCount`).
  final int attentionCount;

  final void Function(ServiceOrderQuery query) onStatTap;

  /// Layout compacto do celular: grade 2×2 com cards e pílulas menores.
  final bool compact;

  /// Relógio injetável para testes do período de "Encerradas em 30 dias".
  final DateTime Function()? clock;

  const DashboardStatsSection({
    super.key,
    required this.statistics,
    required this.onStatTap,
    required this.attentionCount,
    this.compact = false,
    this.clock,
  });

  static String _plural(int count, String singular, String plural) =>
      '$count ${count == 1 ? singular : plural}'.capitalizeAllWords;

  @override
  Widget build(BuildContext context) {
    final openCount = statistics.openTotal;
    final attentionValue = attentionCount;
    final closedCount = statistics.closedInLast30Days;
    final now = (clock ?? DateTime.now)();
    final today = DateTime(now.year, now.month, now.day);
    final thirtyDaysAgo = today.subtract(const Duration(days: 30));

    final cards = <Widget>[
      _KpiCard(
        semanticsId: 'home.stat.open',
        title: 'Em aberto',
        icon: Symbols.handyman,
        iconColor: WsColors.primary,
        value: openCount,
        compact: compact,
        onTap: () => onStatTap(
          ServiceOrderQuery(status: StatusEnum.openValues, size: 12),
        ),
        details: [
          _KpiPill(
            label: _plural(statistics.novo.total, 'nova', 'novas'),
            compact: compact,
            foreground: WsStatusColors.novo.foreground,
            background: WsStatusColors.novo.background,
          ),
          _KpiPill(
            label: _plural(
              statistics.emAndamento.total,
              'em andamento',
              'em andamento',
            ),
            compact: compact,
            foreground: WsStatusColors.emAndamento.foreground,
            background: WsStatusColors.emAndamento.background,
          ),
        ],
      ),
      _KpiCard(
        semanticsId: 'home.stat.attention',
        title: 'Precisam de atenção',
        icon: Symbols.hourglass_top,
        iconColor: WsColors.danger,
        value: attentionValue,
        compact: compact,
        onTap: () => onStatTap(
          const ServiceOrderQuery(
            alert: ServiceOrderAlert.needsAttention,
            size: 12,
          ),
        ),
        details: [
          _KpiPill(
            semanticsId: 'home.stat.revision',
            touchAlignment: AlignmentDirectional.bottomStart,
            tooltip:
                'Conta somente OS em revisão ainda abertas (exclui Entregues e Descartadas).',
            label: _plural(
              statistics.revisao.total,
              'em revisão',
              'em revisão',
            ),
            compact: compact,
            foreground: WsColors.violet,
            background: WsColors.violetTint,
            onTap: () => onStatTap(
              ServiceOrderQuery(
                revision: true,
                status: StatusEnum.openValues,
                size: 12,
              ),
            ),
          ),
          _KpiPill(
            semanticsId: 'home.stat.urgent',
            touchAlignment: AlignmentDirectional.topStart,
            label: _plural(statistics.urgente.total, 'urgente', 'urgentes'),
            compact: compact,
            foreground: WsColors.danger,
            background: WsColors.dangerTint,
            onTap: () => onStatTap(
              ServiceOrderQuery(
                urgency: true,
                status: StatusEnum.openValues,
                size: 12,
              ),
            ),
          ),
        ],
      ),
      _KpiCard(
        semanticsId: 'home.stat.ready',
        title: 'Prontos para entrega',
        icon: Symbols.inventory,
        iconColor: WsStatusColors.pronto.foreground,
        value: statistics.pronto.total,
        compact: compact,
        onTap: () => onStatTap(
          const ServiceOrderQuery(status: [StatusEnum.ready], size: 12),
        ),
        details: [
          _KpiPill(
            label: _plural(statistics.pronto.total, 'pronto', 'prontos'),
            compact: compact,
            foreground: WsStatusColors.pronto.foreground,
            background: WsStatusColors.pronto.background,
          ),
        ],
      ),
      _KpiCard(
        semanticsId: 'home.stat.closed',
        title: 'Encerradas em 30 dias',
        icon: Symbols.task_alt,
        iconColor: WsColors.textMuted,
        value: closedCount,
        compact: compact,
        onTap: () => onStatTap(
          ServiceOrderQuery(
            status: const [StatusEnum.delivered, StatusEnum.disposed],
            initialDepartureDate: thirtyDaysAgo,
            finalDepartureDate: today,
            size: 12,
          ),
        ),
        details: [
          _KpiPill(
            label: _plural(
              statistics.entregue.lastMonth,
              'entregue',
              'entregues',
            ),
            compact: compact,
            foreground: WsStatusColors.entregue.foreground,
            background: WsStatusColors.entregue.background,
          ),
          _KpiPill(
            label: _plural(
              statistics.descartado.lastMonth,
              'descartada',
              'descartadas',
            ),
            compact: compact,
            foreground: WsStatusColors.descartado.foreground,
            background: WsStatusColors.descartado.background,
          ),
        ],
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.md,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: WsSpacing.md,
                  children: [
                    Expanded(child: cards[0]),
                    Expanded(child: cards[1]),
                  ],
                ),
              ),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: WsSpacing.md,
                  children: [
                    Expanded(child: cards[2]),
                    Expanded(child: cards[3]),
                  ],
                ),
              ),
            ],
          );
        }
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.lg,
            children: cards,
          );
        }
        if (constraints.maxWidth < 1024) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.lg,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: WsSpacing.lg,
                  children: [
                    Expanded(child: cards[0]),
                    Expanded(child: cards[1]),
                  ],
                ),
              ),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: WsSpacing.lg,
                  children: [
                    Expanded(child: cards[2]),
                    Expanded(child: cards[3]),
                  ],
                ),
              ),
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.lg,
            children: [for (final card in cards) Expanded(child: card)],
          ),
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String semanticsId;
  final String title;
  final IconData icon;
  final Color iconColor;
  final int value;
  final List<Widget> details;
  final VoidCallback? onTap;
  final bool compact;

  const _KpiCard({
    required this.semanticsId,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.details,
    this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (compact) {
      final titleSlotHeight = MediaQuery.textScalerOf(context).scale(36);
      return WsCard(
        semanticsIdentifier: semanticsId,
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: titleSlotHeight),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.bodySm.copyWith(
                        color: WsColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(icon, size: 18, color: iconColor),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  '$value',
                  style: WsTextStyles.metricLg.copyWith(
                    color: WsColors.textPrimary,
                  ),
                ),
                Wrap(spacing: WsSpacing.xs, runSpacing: 6, children: details),
              ],
            ),
          ],
        ),
      );
    }

    return WsCard(
      semanticsIdentifier: semanticsId,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: WsSpacing.sm,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.bodySm.copyWith(
                    color: WsColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(icon, size: 20, color: iconColor),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$value',
            style: WsTextStyles.metricLg.copyWith(color: WsColors.textPrimary),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: WsSpacing.xs,
                runSpacing: WsSpacing.xs,
                children: details,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiPill extends StatelessWidget {
  final String label;
  final Color foreground;
  final Color background;
  final String? semanticsId;
  final String? tooltip;
  final VoidCallback? onTap;
  final bool compact;

  /// Posição da pílula na área de toque do celular; duas pílulas empilhadas
  /// encostam uma na outra.
  final AlignmentGeometry touchAlignment;

  const _KpiPill({
    required this.label,
    required this.foreground,
    required this.background,
    this.semanticsId,
    this.tooltip,
    this.onTap,
    this.compact = false,
    this.touchAlignment = AlignmentDirectional.centerStart,
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 3 : 2,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: compact ? 4 : WsSpacing.xs,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),
          if (compact)
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: WsTextStyles.labelMd.copyWith(color: foreground),
              ),
            )
          else
            Text(
              label,
              style: WsTextStyles.labelMd.copyWith(color: foreground),
            ),
        ],
      ),
    );

    final Widget pill;
    if (onTap == null) {
      pill = DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(WsRadius.pill),
        ),
        child: content,
      );
    } else {
      pill = Material(
        color: background,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          mouseCursor: SystemMouseCursors.click,
          hoverColor: foreground.withValues(alpha: 0.08),
          splashColor: foreground.withValues(alpha: 0.16),
          highlightColor: foreground.withValues(alpha: 0.12),
          child: content,
        ),
      );
    }

    Widget result = pill;
    if (onTap != null && compact) {
      result = WsTouchTarget(alignment: touchAlignment, child: result);
    } else if (onTap != null) {
      // No desktop, alvo de toque mínimo de 48px (só a pílula é desenhada;
      // a área em volta também aciona o toque).
      result = MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            child: Center(widthFactor: 1, child: result),
          ),
        ),
      );
    }
    if (tooltip != null) {
      result = Tooltip(message: tooltip!, child: result);
    }
    if (semanticsId != null) {
      result = Semantics(
        identifier: semanticsId,
        button: onTap != null,
        child: result,
      );
    }
    return result;
  }
}
