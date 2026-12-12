import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';

/// Banner exibido no topo quando a OS está encerrada (`ENTREGUE` ou `DESCARTADO`).
class ClosedOrderBanner extends StatelessWidget {
  final OrderDetailsViewData data;
  final VoidCallback onOpenNewOrder;
  final VoidCallback? onUndoClosure;

  const ClosedOrderBanner({
    super.key,
    required this.data,
    required this.onOpenNewOrder,
    this.onUndoClosure,
  });

  String _formatRemaining(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    return '${hours}h ${minutes.toString().padLeft(2, '0')}min';
  }

  @override
  Widget build(BuildContext context) {
    final deviceCustomer = data.deviceCustomer;
    final isDisposed = deviceCustomer.deviceStatus == StatusEnum.disposed;
    final departure = deviceCustomer.departureDate;
    final undoRemaining = data.undoRemaining;

    final Color bgColor = isDisposed
        ? const Color(0xFFFEF2F2)
        : const Color(0xFFF0FDF4);
    final Color borderColor = isDisposed
        ? const Color(0xFFFECACA)
        : const Color(0xFFBBF7D0);
    final Color accentColor = isDisposed
        ? Colors.red.shade800
        : Colors.green.shade800;

    final String title = isDisposed
        ? 'OS #${deviceCustomer.deviceId} encerrada como Descartado'
        : 'OS #${deviceCustomer.deviceId} encerrada como Entregue';

    final String subtitle = isDisposed
        ? 'Status final: aparelho descartado não permite abertura de nova OS. Campos operacionais, contatos e revisão estão bloqueados.'
        : departure != null
        ? data.isWithinWarranty && data.warrantyExpiresAt != null
              ? 'Entregue em ${BrFormat.date(departure)} · Garantia ativa até ${BrFormat.date(data.warrantyExpiresAt!)} (nova OS sugerirá revisão).'
              : 'Entregue em ${BrFormat.date(departure)}. Campos operacionais e contatos estão bloqueados.'
        : 'Campos operacionais e contatos estão bloqueados.';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: borderColor,
                foregroundColor: accentColor,
                child: Icon(
                  isDisposed
                      ? Icons.delete_outline
                      : Icons.check_circle_outline,
                  size: 20,
                ),
              ),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: accentColor,
                            ),
                      ),
                      Text(
                        subtitle,
                        style: WsTextStyles.bodySmall.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (data.canUndoClosure &&
                  undoRemaining != null &&
                  onUndoClosure != null)
                Semantics(
                  identifier: 'orderDetails.undoClosure',
                  child: OutlinedButton.icon(
                    onPressed: onUndoClosure,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.orange.shade900,
                      backgroundColor: Colors.white,
                      side: BorderSide(color: Colors.orange.shade400),
                    ),
                    icon: const Icon(Icons.undo, size: 18),
                    label: Text(
                      'Desfazer encerramento (${_formatRemaining(undoRemaining)})',
                    ),
                  ),
                ),
              if (!isDisposed)
                Semantics(
                  identifier: 'orderDetails.openNewOrder',
                  child: FilledButton.icon(
                    onPressed: onOpenNewOrder,
                    style: FilledButton.styleFrom(
                      backgroundColor: WsColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    icon: Icon(
                      data.isWithinWarranty
                          ? Icons.history
                          : Icons.add_circle_outline,
                      size: 18,
                    ),
                    label: Text(
                      data.isWithinWarranty
                          ? 'Abrir nova OS (sugerir revisão)'
                          : 'Abrir nova OS para este aparelho',
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
