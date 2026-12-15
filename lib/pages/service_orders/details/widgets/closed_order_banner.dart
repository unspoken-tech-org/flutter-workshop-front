import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_status_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:material_symbols_icons/symbols.dart';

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

    final Color background = isDisposed
        ? WsColors.dangerTint
        : WsStatusColors.pronto.background;
    final Color border = isDisposed
        ? WsColors.dangerBorder
        : WsColors.success.withValues(alpha: 0.25);
    final Color accent = isDisposed ? WsColors.danger : WsColors.success;

    final String title = isDisposed
        ? '${orderCodeLabel(deviceCustomer.deviceId)} encerrada como Descartado'
        : '${orderCodeLabel(deviceCustomer.deviceId)} encerrada como Entregue';

    final String subtitle = isDisposed
        ? 'Status final: aparelho descartado não permite abertura de nova OS. Campos operacionais, contatos e revisão estão bloqueados.'
        : departure != null
        ? data.isWithinWarranty && data.warrantyExpiresAt != null
              ? 'Entregue em ${BrFormat.date(departure)} · Garantia ativa até ${BrFormat.date(data.warrantyExpiresAt!)} (nova OS sugerirá revisão)'
              : 'Entregue em ${BrFormat.date(departure)}. Campos operacionais e contatos estão bloqueados.'
        : 'Campos operacionais e contatos estão bloqueados.';

    final actions = Wrap(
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
                foregroundColor: WsColors.textPrimary,
                backgroundColor: WsColors.surface,
                side: const BorderSide(color: WsColors.border),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                textStyle: WsTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              icon: const Icon(
                Symbols.undo,
                size: 16,
                color: WsColors.textSecondary,
              ),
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
                foregroundColor: WsColors.onPrimary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                textStyle: WsTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              icon: const Icon(Symbols.add_circle, size: 16),
              label: Text(
                data.isWithinWarranty
                    ? 'Abrir nova OS (sugerir revisão)'
                    : 'Abrir nova OS para este aparelho',
              ),
            ),
          ),
      ],
    );

    final message = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            isDisposed ? Symbols.delete_outline : Symbols.check_circle,
            fill: isDisposed ? 0 : 1,
            size: 22,
            color: accent,
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                title,
                style: WsTextStyles.titleSm.copyWith(
                  color: WsColors.textPrimary,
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
      ],
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 860) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [message, actions],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            spacing: 16,
            children: [
              Expanded(child: message),
              actions,
            ],
          );
        },
      ),
    );
  }
}
