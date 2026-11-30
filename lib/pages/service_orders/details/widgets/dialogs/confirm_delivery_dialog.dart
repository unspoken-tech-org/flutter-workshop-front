import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';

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
    final width = MediaQuery.sizeOf(context).width;
    final days = warrantyDays;
    final hasWarranty = days != null && days > 0;
    final referenceDeparture = existingDepartureDate ?? DateTime.now();
    final expiresAt = hasWarranty
        ? referenceDeparture.add(Duration(days: days))
        : null;

    final message = hasWarranty
        ? 'A garantia deste aparelho é de $days dias e termina em ${BrFormat.date(expiresAt!)}. Confirmar a entrega?'
        : 'Esta OS está sem garantia. Confirmar a entrega?';

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WsRadius.md),
      ),
      backgroundColor: WsColors.surface,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width < 560 ? width : 500),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: hasWarranty
                        ? WsColors.warrantyBg
                        : const Color(0xFFFEF3C7),
                    foregroundColor: hasWarranty
                        ? WsColors.warrantyText
                        : const Color(0xFFB45309),
                    child: Icon(
                      hasWarranty
                          ? Icons.verified_user_outlined
                          : Icons.handshake_outlined,
                      size: 22,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          'Confirmar entrega',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'OS #$orderId',
                          style: const TextStyle(color: WsColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    identifier: 'orderDetails.confirmDelivery.close',
                    child: IconButton(
                      tooltip: 'Fechar',
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: WsColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(WsRadius.md),
                  border: Border.all(color: WsColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Semantics(
                      container: true,
                      identifier: 'orderDetails.confirmDelivery.message',
                      child: Text(
                        message,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: WsColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const Text(
                      'Após a entrega, o prazo de garantia não poderá mais ser editado.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: WsColors.textSecondary,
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
                    identifier: 'orderDetails.confirmDelivery.cancel',
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  Semantics(
                    identifier: 'orderDetails.confirmDelivery.confirm',
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: WsColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(168, 40),
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Confirmar entrega'),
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
