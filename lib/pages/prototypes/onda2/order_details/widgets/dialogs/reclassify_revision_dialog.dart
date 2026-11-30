import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';

/// Modal de confirmação para reclassificar revisão em OS aberta,
/// seguindo o mesmo estilo visual do `OpenRevisionDialog`.
class ReclassifyRevisionDialog extends StatelessWidget {
  final int orderId;
  final bool currentIsRevision;

  const ReclassifyRevisionDialog({
    super.key,
    required this.orderId,
    required this.currentIsRevision,
  });

  static Future<bool?> show(
    BuildContext context, {
    required int orderId,
    required bool currentIsRevision,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => ReclassifyRevisionDialog(
        orderId: orderId,
        currentIsRevision: currentIsRevision,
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

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
              iconBackground: turningOff
                  ? const Color(0xFFFEF3C7)
                  : WsColors.primaryTint,
              iconColor: turningOff ? Colors.orange.shade800 : WsColors.primary,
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
                  spacing: 16,
                  children: [
                    _DialogSection(
                      icon: Icons.warning_amber_rounded,
                      title: 'Impacto para o operador',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: WsColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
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
                                        'A taxa de orçamento padrão será reativada caso ainda esteja zerada.',
                                  ),
                                  _BulletLine(
                                    text:
                                        'O vínculo visual com a OS de origem será removido desta OS.',
                                  ),
                                ]
                              : const [
                                  _BulletLine(
                                    text:
                                        'Esta OS passa a ser classificada como revisão em garantia.',
                                  ),
                                  _BulletLine(
                                    text:
                                        'A taxa de orçamento será zerada para refletir atendimento sem cobrança inicial.',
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
                        backgroundColor: turningOff
                            ? Colors.orange.shade700
                            : WsColors.primary,
                        minimumSize: const Size(168, 40),
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(Icons.check, size: 18),
                      label: Text(
                        turningOff ? 'Tornar OS cobrável' : 'Confirmar revisão',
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
