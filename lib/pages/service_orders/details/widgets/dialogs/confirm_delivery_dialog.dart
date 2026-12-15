import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';

/// A7 / Decisão 13: modal de confirmação antes de encerrar a OS como Entregue.
class ConfirmDeliveryDialog extends StatelessWidget {
  final int orderId;
  final int? warrantyDays;
  final DateTime? existingDepartureDate;

  const ConfirmDeliveryDialog({
    super.key,
    required this.orderId,
    required this.warrantyDays,
    this.existingDepartureDate,
  });

  static Future<bool?> show(
    BuildContext context, {
    required int orderId,
    required int? warrantyDays,
    DateTime? existingDepartureDate,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => ConfirmDeliveryDialog(
        orderId: orderId,
        warrantyDays: warrantyDays,
        existingDepartureDate: existingDepartureDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = warrantyDays;
    final hasWarranty = days != null && days > 0;
    final referenceDeparture = existingDepartureDate ?? DateTime.now();
    final expiresAt = hasWarranty
        ? referenceDeparture.add(Duration(days: days))
        : null;

    final message = hasWarranty
        ? 'A garantia deste aparelho é de $days dias e termina em ${BrFormat.date(expiresAt!)}. Confirmar a entrega?'
        : 'Esta OS está sem garantia. Confirmar a entrega?';

    return WsDialog(
      title: 'Confirmar entrega',
      subtitle: orderCodeLabel(orderId),
      icon: hasWarranty
          ? Icons.verified_user_outlined
          : Icons.handshake_outlined,
      tone: hasWarranty ? WsDialogTone.success : WsDialogTone.warning,
      size: WsDialogSize.md,
      semanticsPrefix: 'orderDetails.confirmDelivery',
      body: WsDialogCallout(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.sm,
          children: [
            Semantics(
              container: true,
              identifier: 'orderDetails.confirmDelivery.message',
              child: Text(
                message,
                style: WsTextStyles.body.copyWith(
                  fontWeight: FontWeight.w500,
                  color: WsColors.textPrimary,
                ),
              ),
            ),
            Text(
              'Após a entrega, o prazo de garantia não poderá mais ser editado.',
              style: WsTextStyles.caption.copyWith(
                color: WsColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'orderDetails.confirmDelivery.cancel',
        onPressed: () => Navigator.of(context).pop(false),
      ),
      primaryAction: WsDialogAction(
        label: 'Confirmar entrega',
        icon: Icons.check,
        semanticsIdentifier: 'orderDetails.confirmDelivery.confirm',
        onPressed: () => Navigator.of(context).pop(true),
      ),
      onClose: () => Navigator.of(context).pop(false),
    );
  }
}
