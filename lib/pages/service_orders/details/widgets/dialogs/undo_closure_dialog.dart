import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';

/// Modal de confirmação para desfazer o encerramento dentro da janela de 4h (A8, A9).
class UndoClosureDialog extends StatelessWidget {
  final int orderId;
  final Duration remaining;
  final StatusEnum currentStatus;
  final StatusEnum previousStatus;
  final int? restoredWarrantyDays;

  const UndoClosureDialog({
    super.key,
    required this.orderId,
    required this.remaining,
    required this.currentStatus,
    required this.previousStatus,
    this.restoredWarrantyDays,
  });

  static Future<bool?> show(
    BuildContext context, {
    required int orderId,
    required Duration remaining,
    required StatusEnum currentStatus,
    required StatusEnum previousStatus,
    int? restoredWarrantyDays,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => UndoClosureDialog(
        orderId: orderId,
        remaining: remaining,
        currentStatus: currentStatus,
        previousStatus: previousStatus,
        restoredWarrantyDays: restoredWarrantyDays,
      ),
    );
  }

  String _formatRemaining(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    return '${hours}h ${minutes.toString().padLeft(2, '0')}min';
  }

  @override
  Widget build(BuildContext context) {
    final isDisposed = currentStatus == StatusEnum.disposed;
    final warrantyDays = restoredWarrantyDays;

    return WsDialog(
      title: 'Desfazer encerramento',
      subtitle:
          '${orderCodeLabel(orderId)} · Janela restante: ${_formatRemaining(remaining)}',
      icon: Icons.undo,
      tone: WsDialogTone.warning,
      size: WsDialogSize.md,
      semanticsPrefix: 'orderDetails.undoClosure',
      body: WsDialogCallout(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.sm,
          children: [
            Text(
              'O QUE ACONTECE AO CONFIRMAR',
              style: WsTextStyles.caption.copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
                color: WsColors.textSecondary,
              ),
            ),
            Text(
              '• O status da OS volta para "${previousStatus.displayName}".',
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textPrimary),
            ),
            Text(
              '• A data de saída será limpa automaticamente.',
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textPrimary),
            ),
            if (isDisposed)
              Text(
                warrantyDays != null && warrantyDays > 0
                    ? '• O prazo de garantia volta para $warrantyDays dias.'
                    : '• A OS permanece sem garantia (como antes do descarte).',
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
            Text(
              '• Os campos operacionais e contatos voltam a ficar editáveis.',
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textPrimary),
            ),
          ],
        ),
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'orderDetails.undoClosure.cancel',
        onPressed: () => Navigator.of(context).pop(false),
      ),
      primaryAction: WsDialogAction(
        label: 'Desfazer encerramento',
        icon: Icons.undo,
        semanticsIdentifier: 'orderDetails.undoClosure.confirm',
        onPressed: () => Navigator.of(context).pop(true),
      ),
      onClose: () => Navigator.of(context).pop(false),
    );
  }
}
