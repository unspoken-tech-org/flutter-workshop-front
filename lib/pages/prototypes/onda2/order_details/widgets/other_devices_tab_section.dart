import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';
import 'package:flutter_workshop_front/widgets/customer_device/revision_chip.dart';
import 'package:flutter_workshop_front/widgets/customer_device/urgency_chip.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/status_cell.dart';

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
      itemBuilder: (context, index) {
        final device = devices[index];
        final latest = device.latestOrder;

        return Semantics(
          identifier: 'proto.orderDetails.otherDevice.${device.code}',
          child: HoverableCard(
            onTap: () => onTapOrder(latest.orderId),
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: WsColors.primaryTint,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: WsColors.primaryBorder),
                      ),
                      child: Text(
                        device.code,
                        style: WsTextStyles.h5.copyWith(
                          color: WsColors.primaryDark,
                        ),
                      ),
                    ),
                    Text(
                      '${device.fullTitle} (${device.colors.join(', ')})',
                      style: WsTextStyles.h4,
                    ),
                    if (device.label != null && device.label!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 4,
                          children: [
                            const Icon(
                              Icons.label_outline,
                              size: 14,
                              color: Colors.black54,
                            ),
                            Text(
                              device.label!,
                              style: WsTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (device.withinWarranty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.green.shade300),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 4,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 14,
                              color: Colors.green.shade800,
                            ),
                            Text(
                              'Dentro da garantia',
                              style: WsTextStyles.caption.copyWith(
                                color: Colors.green.shade900,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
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
                Semantics(
                  identifier:
                      'proto.orderDetails.otherDevice.${device.code}.latestOrder',
                  button: true,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: InkWell(
                      onTap: () => onTapOrder(latest.orderId),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 6,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Última OS: OS-${latest.orderId}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: WsColors.textPrimary,
                                  ),
                                ),
                                StatusCell(
                                  status: latest.status,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 3,
                                    horizontal: 10,
                                  ),
                                ),
                                UrgencyChip(hasUrgency: latest.hasUrgency),
                                RevisionChip(revision: latest.isRevision),
                                Text(
                                  'Entrada: ${BrFormat.date(latest.entryDate)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              latest.problem,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF374151),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
        Icon(icon, size: 13, color: Colors.grey.shade600),
        Text(text, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
      ],
    );
  }
}
