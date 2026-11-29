import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';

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
    final width = MediaQuery.sizeOf(context).width;
    final turningOff = currentIsRevision;
    final title = turningOff
        ? 'Remover marcação de revisão'
        : 'Marcar como revisão';
    final subtitle = turningOff
        ? 'OS #$orderId deixará de ser tratada como revisão'
        : 'OS #$orderId passará a ser tratada como revisão';

    // A5 / Decisão 13: aviso quando a origem está com garantia vencida ou sem garantia.
    String? warrantyWarning;
    if (!turningOff && originOrder != null) {
      final expiresAt = originOrder!.warrantyExpiresAt;
      if (expiresAt == null) {
        warrantyWarning =
            'A OS de origem (#${originOrder!.orderId}) não tinha garantia. Marcar como revisão mesmo assim?';
      } else if (!originOrder!.isWithinWarranty) {
        warrantyWarning =
            'A garantia venceu em ${BrFormat.date(expiresAt)}. Marcar como revisão mesmo assim?';
      }
    }

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WsRadius.md),
      ),
      backgroundColor: WsColors.surface,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width < 560 ? width : 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DialogHeader(
              icon: Icons.history,
              iconBackground: turningOff || warrantyWarning != null
                  ? const Color(0xFFFEF3C7)
                  : WsColors.primaryTint,
              iconColor: turningOff || warrantyWarning != null
                  ? Colors.orange.shade800
                  : WsColors.primary,
              title: title,
              subtitle: subtitle,
              closeSemanticsId: 'proto.orderDetails.reclassifyRevision.close',
              onClose: () => Navigator.of(context).pop(false),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    if (warrantyWarning != null)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(WsRadius.md),
                          border: Border.all(color: const Color(0xFFFCD34D)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 10,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 20,
                              color: Colors.orange.shade900,
                            ),
                            Expanded(
                              child: Text(
                                warrantyWarning,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.orange.shade900,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    _DialogSection(
                      icon: Icons.info_outline,
                      title: 'Impacto para o operador',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: WsColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(WsRadius.md),
                          border: Border.all(color: WsColors.border),
                        ),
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
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 10,
                children: [
                  Semantics(
                    identifier: 'proto.orderDetails.reclassifyRevision.cancel',
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  Semantics(
                    identifier: 'proto.orderDetails.reclassifyRevision.confirm',
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: turningOff || warrantyWarning != null
                            ? Colors.orange.shade700
                            : WsColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(168, 40),
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(Icons.check, size: 18),
                      label: Text(
                        turningOff
                            ? 'Tornar OS cobrável'
                            : warrantyWarning != null
                            ? 'Marcar mesmo assim'
                            : 'Confirmar revisão',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogHeader extends StatelessWidget {
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String closeSemanticsId;
  final VoidCallback onClose;

  const _DialogHeader({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.closeSemanticsId,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: iconBackground,
            foregroundColor: iconColor,
            child: Icon(icon, size: 22),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w500),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(color: WsColors.textSecondary),
                ),
              ],
            ),
          ),
          Semantics(
            identifier: closeSemanticsId,
            child: IconButton(
              tooltip: 'Fechar',
              onPressed: onClose,
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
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
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            Icon(icon, size: 16, color: color),
            Flexible(
              child: Text(
                title.toUpperCase(),
                style: const TextStyle(
                  fontSize: 13,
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
      spacing: 8,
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
            style: const TextStyle(fontSize: 13, color: WsColors.textPrimary),
          ),
        ),
      ],
    );
  }
}
