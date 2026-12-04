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
      alertTone: _AlertTone.warning,
      title: 'Prontos para retirada',
      subtitle: 'Sem retirada há mais de ${alerts.readyDays} dias',
      count: alerts.readyAwaitingPickupCount,
      onTap: () => onAlertTap(
        const ServiceOrderQuery(
          alert: ServiceOrderAlert.readyAwaitingPickup,
          size: 12,
        ),
      ),
    );
    final withoutContact = _AlertCard(
      semanticsIdentifier: 'home.alert.withoutContact',
      alertTone: _AlertTone.danger,
      title: 'Sem retorno ao cliente',
      subtitle:
          '${alerts.withoutContactWaitingCount} aguardando · '
          '${alerts.withoutContactNotApprovedCount} não aprovados '
          '(+${alerts.noContactDays}d)',
      count: alerts.withoutContactCount,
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

enum _AlertTone { warning, danger }

/// Card "Action Strip" (WORKS-20): faixa lateral colorida, título e subtexto
/// para o balcão e, à direita, o número em destaque (ou a pílula "Tudo em
/// dia" quando zerado) com o chevron.
class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.semanticsIdentifier,
    required this.alertTone,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.onTap,
  });

  final String semanticsIdentifier;
  final _AlertTone alertTone;
  final String title;
  final String subtitle;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final clear = count == 0;
    final accent = clear
        ? WsColors.success
        : switch (alertTone) {
            _AlertTone.warning => WsColors.warning,
            _AlertTone.danger => WsColors.danger,
          };
    final countColor = switch (alertTone) {
      _AlertTone.warning => WsColors.warningText,
      _AlertTone.danger => WsColors.dangerText,
    };

    return WsCard(
      onTap: onTap,
      semanticsIdentifier: semanticsIdentifier,
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(WsRadius.sm),
                  bottomLeft: Radius.circular(WsRadius.sm),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: WsSpacing.lg,
                  vertical: WsSpacing.md,
                ),
                child: Row(
                  spacing: WsSpacing.md,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 2,
                        children: [
                          Text(
                            title,
                            style: WsTextStyles.body.copyWith(
                              color: WsColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: WsTextStyles.caption.copyWith(
                              color: WsColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (clear)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: WsColors.successTint,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Tudo em dia',
                          style: WsTextStyles.caption.copyWith(
                            color: WsColors.successText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else
                      Text(
                        '$count',
                        style: WsTextStyles.h2.copyWith(
                          color: countColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    const Icon(
                      Icons.chevron_right,
                      size: 20,
                      color: WsColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
