import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Seção "Alertas operacionais" da Home (Stitch: card com linhas, contador e
/// chevron). Os dois alertas abrem a listagem de OS já filtrada pelo
/// respectivo `alert=`; os limiares vêm de `operationalAlerts.thresholds`.
class OperationalAlertsSection extends StatelessWidget {
  const OperationalAlertsSection({
    super.key,
    required this.alerts,
    required this.onAlertTap,
    this.compact = false,
  });

  final OperationalAlerts alerts;
  final void Function(ServiceOrderQuery query) onAlertTap;
  final bool compact;

  bool get _allClear =>
      alerts.readyAwaitingPickupCount == 0 && alerts.withoutContactCount == 0;

  @override
  Widget build(BuildContext context) {
    final readyCount = alerts.readyAwaitingPickupCount;
    final withoutContactCount = alerts.withoutContactCount;

    return Material(
      color: WsColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WsRadius.md),
        side: const BorderSide(color: WsColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, compact ? 14 : 16, 16, 12),
            child: Row(
              spacing: 6,
              children: [
                Expanded(
                  child: Text(
                    'Alertas operacionais',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WsTextStyles.headlineMd.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                ),
                if (_allClear)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: WsColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Text(
                        'Tudo em dia',
                        style: WsTextStyles.labelMd.copyWith(
                          color: WsColors.success,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: WsColors.border),
          _AlertRow(
            compact: compact,
            semanticsIdentifier: 'home.alert.readyAwaitingPickup',
            iconColor: readyCount == 0 ? WsColors.success : WsColors.warning,
            title: 'Prontos para retirada',
            subtitle: 'Sem retirada há mais de ${alerts.readyDays} dias',
            count: readyCount,
            onTap: () => onAlertTap(
              const ServiceOrderQuery(
                alert: ServiceOrderAlert.readyAwaitingPickup,
                size: 12,
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: WsColors.border),
          _AlertRow(
            compact: compact,
            semanticsIdentifier: 'home.alert.withoutContact',
            iconColor: withoutContactCount == 0
                ? WsColors.success
                : WsColors.danger,
            title: 'Sem retorno ao cliente',
            subtitle:
                '${alerts.withoutContactWaitingCount} aguardando · '
                '${alerts.withoutContactNotApprovedCount} não aprovados '
                '(+${alerts.noContactDays}d)',
            count: withoutContactCount,
            onTap: () => onAlertTap(
              const ServiceOrderQuery(
                alert: ServiceOrderAlert.withoutContact,
                size: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.compact,
    required this.semanticsIdentifier,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.onTap,
  });

  final String semanticsIdentifier;
  final Color iconColor;
  final String title;
  final String subtitle;
  final int count;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsIdentifier,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onTap,
          hoverColor: WsColors.surfaceHover,
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: compact ? 12 : 14,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: 12,
              children: [
                Icon(Symbols.check_circle, size: 18, color: iconColor),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WsTextStyles.bodyMd.copyWith(
                          color: WsColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: WsTextStyles.bodySm.copyWith(
                          color: WsColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '$count',
                  style: WsTextStyles.monoSm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: WsColors.textMuted,
                  ),
                ),
                const Icon(
                  Symbols.chevron_right,
                  size: 16,
                  color: WsColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
