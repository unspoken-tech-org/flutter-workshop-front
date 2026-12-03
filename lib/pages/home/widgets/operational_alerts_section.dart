import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';

/// Seção "Alertas operacionais" da Home (WORKS-12).
///
/// Dois cards clicáveis abrem a listagem de OS já filtrada pelo respectivo
/// `alert=`; os limiares vêm de `operationalAlerts.thresholds` e as contagens
/// de `readyAwaitingPickupCount` / `withoutContactCount`.
class OperationalAlertsSection extends StatelessWidget {
  const OperationalAlertsSection({
    super.key,
    required this.alerts,
    required this.onAlertTap,
  });

  final OperationalAlerts alerts;
  final void Function(ServiceOrderQuery query) onAlertTap;

  @override
  Widget build(BuildContext context) {
    final ready = _AlertCard(
      semanticsIdentifier: 'home.alert.readyAwaitingPickup',
      icon: Icons.inventory_2_outlined,
      toneColor: WsColors.warningText,
      toneTint: WsColors.warningTint,
      toneBorder: WsColors.warningBorder,
      title: 'Prontos sem retirada (> ${alerts.readyDays} dias)',
      count: alerts.readyAwaitingPickupCount,
      footnote: 'OS prontas aguardando o cliente',
      onTap: () => onAlertTap(
        const ServiceOrderQuery(
          alert: ServiceOrderAlert.readyAwaitingPickup,
          size: 12,
        ),
      ),
    );
    final withoutContact = _AlertCard(
      semanticsIdentifier: 'home.alert.withoutContact',
      icon: Icons.contact_phone_outlined,
      toneColor: WsColors.dangerText,
      toneTint: WsColors.dangerTint,
      toneBorder: WsColors.dangerBorder,
      title: 'Sem contato (> ${alerts.noContactDays} dias)',
      count: alerts.withoutContactCount,
      footnote:
          '${alerts.withoutContactWaitingCount} aguardando · '
          '${alerts.withoutContactNotApprovedCount} não aprovados',
      onTap: () => onAlertTap(
        const ServiceOrderQuery(
          alert: ServiceOrderAlert.withoutContact,
          size: 12,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.md,
      children: [
        const Text('Alertas operacionais', style: WsTextStyles.sectionTitle),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 820) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: WsSpacing.md,
                children: [ready, withoutContact],
              );
            }
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: WsSpacing.md,
                children: [
                  Expanded(child: ready),
                  Expanded(child: withoutContact),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.semanticsIdentifier,
    required this.icon,
    required this.toneColor,
    required this.toneTint,
    required this.toneBorder,
    required this.title,
    required this.count,
    required this.footnote,
    required this.onTap,
  });

  final String semanticsIdentifier;
  final IconData icon;
  final Color toneColor;
  final Color toneTint;
  final Color toneBorder;
  final String title;
  final int count;
  final String footnote;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WsCard(
      onTap: onTap,
      semanticsIdentifier: semanticsIdentifier,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.md,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: toneTint,
              borderRadius: BorderRadius.circular(WsRadius.sm),
              border: Border.all(color: toneBorder),
            ),
            child: Icon(icon, size: 20, color: toneColor),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  title,
                  style: WsTextStyles.body2.copyWith(
                    color: WsColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$count',
                  style: WsTextStyles.h2.copyWith(
                    color: toneColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  footnote,
                  style: WsTextStyles.caption.copyWith(
                    color: WsColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.chevron_right,
              size: 20,
              color: WsColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
