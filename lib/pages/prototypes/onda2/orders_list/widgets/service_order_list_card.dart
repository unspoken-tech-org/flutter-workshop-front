import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_mock_data.dart';
import 'package:flutter_workshop_front/widgets/customer_device/revision_chip.dart';
import 'package:flutter_workshop_front/widgets/customer_device/urgency_chip.dart';
import 'package:flutter_workshop_front/widgets/device/date_text.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';
import 'package:flutter_workshop_front/widgets/shared/status_cell.dart';

class ServiceOrderListCard extends StatelessWidget {
  final ServiceOrderListItemMock order;
  final VoidCallback onTap;

  const ServiceOrderListCard({
    super.key,
    required this.order,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'proto.ordersList.card.${order.orderNumber}',
      container: true,
      child: HoverableCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Text(
                        order.formattedOrderCode,
                        style: WsTextStyles.h4.copyWith(color: WsColors.dark),
                      ),
                      WsDeviceCodeBadge(code: order.formattedDeviceCode),
                      if (order.label != null)
                        _MetadataChip(
                          icon: Icons.label_outline,
                          text: order.label!,
                        ),
                      if (order.serialNumber != null)
                        _MetadataChip(
                          icon: Icons.qr_code,
                          text: 'S/N: ${order.serialNumber!}',
                        ),
                      UrgencyChip(hasUrgency: order.hasUrgency),
                      RevisionChip(revision: order.hasRevision),
                    ],
                  ),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      Text(
                        order.budget.toBrCurrency,
                        style: WsTextStyles.h4.copyWith(
                          color: WsColors.secondaryDark,
                        ),
                      ),
                      StatusCell(
                        status: order.status,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 16,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.person_outline_rounded, size: 16),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          order.customerName,
                          style: WsTextStyles.h5.copyWith(color: WsColors.dark),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.devices_other_outlined,
                        size: 16,
                        color: WsColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${order.typeBrandModel} · ${order.colors.join(' / ')}',
                          style: WsTextStyles.body2.copyWith(
                            color: WsColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              order.problem,
              style: WsTextStyles.body2.copyWith(color: WsColors.dark),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 18,
              runSpacing: 4,
              children: [
                DateText(label: 'Entrada', date: order.entryDate),
                DateText(label: 'Saída', date: order.departureDate),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetadataChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetadataChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WsColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: WsColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: WsTextStyles.caption.copyWith(color: WsColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
