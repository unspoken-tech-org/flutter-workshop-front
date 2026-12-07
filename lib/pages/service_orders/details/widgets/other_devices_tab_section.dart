import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';

/// Aba "Outros Aparelhos" no novo padrão visual de aparelhos físicos (Onda 2):
/// `AP-XXXX`, tipo/marca/modelo/cores, `label`, `serialNumber`, qtd. de OS,
/// badge "Dentro da garantia" e resumo da última OS clicável com cursor pointer.
class OtherDevicesTabSection extends StatelessWidget {
  final List<OtherPhysicalDeviceSummary> devices;
  final ValueChanged<int> onTapOrder;

  const OtherDevicesTabSection({
    super.key,
    required this.devices,
    required this.onTapOrder,
  });

  @override
  Widget build(BuildContext context) {
    if (devices.isEmpty) {
      return const EmptyListWidget(
        message: 'Não foram encontrados outros aparelhos para este cliente',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(4),
      itemCount: devices.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) =>
          OtherDeviceCard(device: devices[index], onTapOrder: onTapOrder),
    );
  }
}

/// Card de um outro aparelho físico do cliente (aba "Outros Aparelhos").
class OtherDeviceCard extends StatelessWidget {
  final OtherPhysicalDeviceSummary device;
  final ValueChanged<int> onTapOrder;

  const OtherDeviceCard({
    super.key,
    required this.device,
    required this.onTapOrder,
  });

  @override
  Widget build(BuildContext context) {
    final latest = device.latestOrder;

    return Semantics(
      identifier: 'orderDetails.otherDevice.${device.code}',
      child: HoverableCard(
        onTap: latest == null ? null : () => onTapOrder(latest.orderId),
        padding: const EdgeInsets.all(16),
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                WsDeviceCodeBadge(code: device.code),
                Text(
                  '${device.fullTitle} (${device.colors.join(', ')})',
                  style: WsTextStyles.cardTitle.copyWith(
                    color: WsColors.textPrimary,
                  ),
                ),
                if (device.label != null && device.label!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: WsColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: WsColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        const Icon(
                          Icons.label_outline,
                          size: 14,
                          color: WsColors.textSecondary,
                        ),
                        Text(
                          device.label!,
                          style: WsTextStyles.badge.copyWith(
                            color: WsColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (device.withinWarranty) const WsWarrantyBadge(),
              ],
            ),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                if (device.serialNumber != null &&
                    device.serialNumber!.isNotEmpty)
                  _MetaChip(
                    icon: Icons.tag,
                    text: 'Série: ${device.serialNumber}',
                  ),
                _MetaChip(
                  icon: Icons.assignment_outlined,
                  text:
                      '${device.ordersCount} ${device.ordersCount == 1 ? 'OS registrada' : 'OS registradas'}',
                ),
              ],
            ),
            if (latest != null) ...[
              Text(
                'Última OS',
                style: WsTextStyles.caption.copyWith(
                  color: WsColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              OrderStatusCompactCard(
                semanticsId:
                    'orderDetails.otherDevice.${device.code}.latestOrder',
                orderNumber: latest.orderId,
                status: latest.status,
                problem: latest.problem,
                entryDate: latest.entryDate,
                departureDate: latest.departureDate,
                value: latest.serviceValue,
                hasUrgency: latest.hasUrgency,
                isRevision: latest.isRevision,
                onTap: () => onTapOrder(latest.orderId),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(icon, size: 13, color: WsColors.textSecondary),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: WsTextStyles.caption.copyWith(color: WsColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
