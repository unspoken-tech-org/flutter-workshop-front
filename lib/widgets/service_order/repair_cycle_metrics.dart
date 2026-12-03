import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:intl/intl.dart';

/// "Referência de prazo" da Nova OS (WORKS-20, chips métricos): um único
/// cabeçalho de 90 dias sobre dois chips — média geral e média do tipo
/// selecionado. Ids: `newOrder.repairCycle.general` e
/// `newOrder.repairCycle.deviceType`.
class RepairCycleMetrics extends StatelessWidget {
  const RepairCycleMetrics({
    super.key,
    required this.alerts,
    required this.deviceTypeName,
  });

  final OperationalAlerts alerts;

  /// Tipo do aparelho; vazio mostra só o chip geral.
  final String deviceTypeName;

  static final NumberFormat _decimal = NumberFormat('#,##0.0', 'pt_BR');

  static String formatDays(double? days) {
    if (days == null) return 'Sem amostra';
    return '${_decimal.format(days)} dia${days == 1 ? '' : 's'}';
  }

  @override
  Widget build(BuildContext context) {
    final type = deviceTypeName.trim();
    final byType = type.isEmpty ? null : alerts.forDeviceType(type);
    final sample = byType?.sampleCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        const Row(
          spacing: 6,
          children: [
            Icon(
              Icons.timelapse_outlined,
              size: 15,
              color: WsColors.textSecondary,
            ),
            Text(
              'Referência de prazo · Últimos 90 dias',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: WsColors.textSecondary,
              ),
            ),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(
              child: _MetricChip(
                semanticsIdentifier: 'newOrder.repairCycle.general',
                label: 'Geral',
                value: formatDays(alerts.averageRepairDays),
                highlighted: false,
              ),
            ),
            if (type.isNotEmpty)
              Expanded(
                child: _MetricChip(
                  semanticsIdentifier: 'newOrder.repairCycle.deviceType',
                  label: type,
                  value: formatDays(byType?.averageDays),
                  footnote: sample == null || sample <= 0 ? null : '$sample OS',
                  highlighted: true,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.semanticsIdentifier,
    required this.label,
    required this.value,
    required this.highlighted,
    this.footnote,
  });

  final String semanticsIdentifier;
  final String label;
  final String value;
  final String? footnote;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final semanticsLabel = [label, value, ?footnote].join(' · ');
    return Semantics(
      identifier: semanticsIdentifier,
      container: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: highlighted ? WsColors.primaryTint : WsColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          border: Border.all(
            color: highlighted ? WsColors.primaryBorder : WsColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: highlighted
                    ? WsColors.primaryDark
                    : WsColors.textSecondary,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: WsColors.textPrimary,
              ),
            ),
            if (footnote != null)
              Text(
                footnote!,
                style: const TextStyle(fontSize: 11, color: WsColors.textMuted),
              ),
          ],
        ),
      ),
    );
  }
}
