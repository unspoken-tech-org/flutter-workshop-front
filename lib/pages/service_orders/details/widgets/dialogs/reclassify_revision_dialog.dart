import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';

/// Modal de confirmação para reclassificar revisão em OS aberta (A1, A2/D-4, A3, A5).
class ReclassifyRevisionDialog extends StatelessWidget {
  final int orderId;
  final bool currentIsRevision;
  final DeviceOrderHistoryItem? originOrder;

  const ReclassifyRevisionDialog({
    super.key,
    required this.orderId,
    required this.currentIsRevision,
    this.originOrder,
  });

  static Future<bool?> show(
    BuildContext context, {
    required int orderId,
    required bool currentIsRevision,
    DeviceOrderHistoryItem? originOrder,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => ReclassifyRevisionDialog(
        orderId: orderId,
        currentIsRevision: currentIsRevision,
        originOrder: originOrder,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final turningOff = currentIsRevision;
    final title = turningOff
        ? 'Remover marcação de revisão'
        : 'Marcar como revisão';
    final subtitle = turningOff
        ? '${orderCodeLabel(orderId)} deixará de ser tratada como revisão'
        : '${orderCodeLabel(orderId)} passará a ser tratada como revisão';

    // A5 / Decisão 13: aviso quando a origem está com garantia vencida ou sem garantia.
    String? warrantyWarning;
    if (!turningOff && originOrder != null) {
      final expiresAt = originOrder!.warrantyExpiresAt;
      if (expiresAt == null) {
        warrantyWarning =
            'A OS de origem (${orderCodeLabel(originOrder!.orderId)}) não tinha garantia. Marcar como revisão mesmo assim?';
      } else if (!originOrder!.isWithinWarranty) {
        warrantyWarning =
            'A garantia venceu em ${BrFormat.date(expiresAt)}. Marcar como revisão mesmo assim?';
      }
    }

    final warning = warrantyWarning;
    final useWarningTone = turningOff || warning != null;

    return WsDialog(
      title: title,
      subtitle: subtitle,
      icon: Icons.history,
      tone: useWarningTone ? WsDialogTone.warning : WsDialogTone.primary,
      size: WsDialogSize.md,
      semanticsPrefix: 'orderDetails.reclassifyRevision',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.md,
        children: [
          if (warning != null)
            WsDialogCallout(
              tone: WsDialogTone.warning,
              icon: Icons.warning_amber_rounded,
              padding: const EdgeInsets.all(14),
              child: Text(
                warning,
                style: WsTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: WsColors.warningText,
                ),
              ),
            ),
          _DialogSection(
            icon: Icons.info_outline,
            title: 'Impacto para o operador',
            child: WsDialogCallout(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: turningOff
                    ? const [
                        _BulletLine(
                          text:
                              'Esta OS deixa de ser uma revisão sem cobrança e passa a ser uma OS cobrável.',
                        ),
                        _BulletLine(
                          text:
                              'Taxa e valor ficam em R\$ 0,00; informe-os ao editar a OS.',
                        ),
                        _BulletLine(
                          text:
                              'O vínculo com a OS de origem é mantido para histórico.',
                        ),
                      ]
                    : const [
                        _BulletLine(
                          text:
                              'Esta OS passa a ser classificada como revisão em garantia.',
                        ),
                        _BulletLine(
                          text:
                              'Taxa de orçamento e valor do serviço serão zerados e bloqueados (sem cobrança).',
                        ),
                      ],
              ),
            ),
          ),
        ],
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'orderDetails.reclassifyRevision.cancel',
        onPressed: () => Navigator.of(context).pop(false),
      ),
      primaryAction: WsDialogAction(
        label: turningOff
            ? 'Tornar OS cobrável'
            : warning != null
            ? 'Marcar mesmo assim'
            : 'Confirmar revisão',
        icon: Icons.check,
        semanticsIdentifier: 'orderDetails.reclassifyRevision.confirm',
        onPressed: () => Navigator.of(context).pop(true),
      ),
      onClose: () => Navigator.of(context).pop(false),
    );
  }
}

class _DialogSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const _DialogSection({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    const color = WsColors.textSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.sm,
      children: [
        Row(
          spacing: WsSpacing.sm,
          children: [
            Icon(icon, size: 16, color: color),
            Flexible(
              child: Text(
                title.toUpperCase(),
                style: WsTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                  color: color,
                ),
              ),
            ),
          ],
        ),
        child,
      ],
    );
  }
}

class _BulletLine extends StatelessWidget {
  final String text;

  const _BulletLine({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.sm,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              color: WsColors.textSecondary,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: WsTextStyles.bodySmall.copyWith(color: WsColors.textPrimary),
          ),
        ),
      ],
    );
  }
}
