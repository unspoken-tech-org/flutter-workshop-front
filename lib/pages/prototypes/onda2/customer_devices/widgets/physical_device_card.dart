import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_mock_data.dart';
import 'package:flutter_workshop_front/widgets/customer_device/revision_chip.dart';
import 'package:flutter_workshop_front/widgets/customer_device/urgency_chip.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';
import 'package:flutter_workshop_front/widgets/shared/status_cell.dart';

class PhysicalDeviceCard extends StatelessWidget {
  final ProtoPhysicalDevice device;
  final bool isExpanded;
  final DateTime referenceDate;
  final VoidCallback onToggleExpand;
  final VoidCallback onNewOrder;
  final VoidCallback onAddSimilar;

  const PhysicalDeviceCard({
    super.key,
    required this.device,
    required this.isExpanded,
    required this.referenceDate,
    required this.onToggleExpand,
    required this.onNewOrder,
    required this.onAddSimilar,
  });

  @override
  Widget build(BuildContext context) {
    final sortedOrders = device.sortedOrdersDesc;
    final latestOrder = device.latestOrder;
    final withinWarranty = device.isWithinWarrantyAt(referenceDate);

    return HoverableCard(
      padding: const EdgeInsets.all(16),
      borderRadius: const BorderRadius.all(Radius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PhysicalDeviceCardHeader(
            device: device,
            withinWarranty: withinWarranty,
          ),
          const SizedBox(height: 12),
          _PhysicalDeviceMetadata(device: device),
          if (latestOrder != null) ...[
            const SizedBox(height: 12),
            _LatestOrderSummaryBox(
              order: latestOrder,
              onTap: () => WsNavigator.pushOnda2OrderDetails(context),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          _PhysicalDeviceActionsRow(
            deviceCode: device.code,
            ordersCount: sortedOrders.length,
            isExpanded: isExpanded,
            onNewOrder: onNewOrder,
            onAddSimilar: onAddSimilar,
            onToggleExpand: onToggleExpand,
          ),
          if (isExpanded && sortedOrders.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ExpandedOrdersList(
              orders: sortedOrders,
              referenceDate: referenceDate,
            ),
          ],
        ],
      ),
    );
  }
}

class _PhysicalDeviceCardHeader extends StatelessWidget {
  final ProtoPhysicalDevice device;
  final bool withinWarranty;

  const _PhysicalDeviceCardHeader({
    required this.device,
    required this.withinWarranty,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: WsColors.primaryTint,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: WsColors.primaryBorder),
          ),
          child: Text(
            device.code,
            style: WsTextStyles.h5.copyWith(color: WsColors.primaryDark),
          ),
        ),
        Text('${device.fullTitle} (${device.colors})', style: WsTextStyles.h3),
        if (device.label != null && device.label!.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.label_outline,
                  size: 14,
                  color: Colors.black54,
                ),
                const SizedBox(width: 4),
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
        if (withinWarranty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade300),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 14,
                  color: Colors.green.shade800,
                ),
                const SizedBox(width: 4),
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.blueGrey.shade50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${device.orders.length} OS',
            style: WsTextStyles.caption.copyWith(
              color: Colors.blueGrey.shade800,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _PhysicalDeviceMetadata extends StatelessWidget {
  final ProtoPhysicalDevice device;

  const _PhysicalDeviceMetadata({required this.device});

  @override
  Widget build(BuildContext context) {
    final hasSerial =
        device.serialNumber != null && device.serialNumber!.isNotEmpty;
    final hasNotes =
        device.physicalNotes != null && device.physicalNotes!.isNotEmpty;

    if (!hasSerial && !hasNotes) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        if (hasSerial)
          Row(
            children: [
              const Icon(Icons.qr_code_2, size: 16, color: Colors.black54),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Nº de série: ${device.serialNumber}',
                  style: WsTextStyles.body2.copyWith(color: Colors.black87),
                ),
              ),
            ],
          ),
        if (hasNotes)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.sticky_note_2_outlined,
                size: 16,
                color: Colors.black54,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  device.physicalNotes!,
                  style: WsTextStyles.body2.copyWith(color: Colors.black54),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _LatestOrderSummaryBox extends StatelessWidget {
  final ProtoServiceOrder order;
  final VoidCallback onTap;

  const _LatestOrderSummaryBox({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'proto.customerDevices.latestOrder.${order.orderNumber}',
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Material(
          color: const Color(0xFFF8F9FB),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            hoverColor: WsColors.primary.withAlpha(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE6E8EC)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Última OS: #${order.orderNumber}',
                              style: WsTextStyles.h5,
                            ),
                            StatusCell(
                              status: order.status,
                              padding: const EdgeInsets.symmetric(
                                vertical: 3,
                                horizontal: 10,
                              ),
                            ),
                            UrgencyChip(hasUrgency: order.hasUrgency),
                            RevisionChip(revision: order.isRevision),
                            Text(
                              order.entryDate.formatDate(),
                              style: WsTextStyles.caption.copyWith(
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: Colors.black45,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    order.problem,
                    style: WsTextStyles.body2.copyWith(color: Colors.black87),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhysicalDeviceActionsRow extends StatelessWidget {
  final String deviceCode;
  final int ordersCount;
  final bool isExpanded;
  final VoidCallback onNewOrder;
  final VoidCallback onAddSimilar;
  final VoidCallback onToggleExpand;

  const _PhysicalDeviceActionsRow({
    required this.deviceCode,
    required this.ordersCount,
    required this.isExpanded,
    required this.onNewOrder,
    required this.onAddSimilar,
    required this.onToggleExpand,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Semantics(
              identifier: 'proto.customerDevices.newOrder.$deviceCode',
              child: FilledButton.icon(
                onPressed: onNewOrder,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Nova OS'),
              ),
            ),
            Semantics(
              identifier: 'proto.customerDevices.addSimilar.$deviceCode',
              child: Tooltip(
                message:
                    'Cadastra um novo aparelho físico com o mesmo tipo, marca e modelo',
                child: OutlinedButton.icon(
                  onPressed: onAddSimilar,
                  icon: const Icon(Icons.devices_other_outlined, size: 18),
                  label: const Text('Novo aparelho igual'),
                ),
              ),
            ),
          ],
        ),
        Semantics(
          identifier: 'proto.customerDevices.toggleExpand.$deviceCode',
          child: TextButton.icon(
            onPressed: onToggleExpand,
            icon: Icon(
              isExpanded ? Icons.expand_less : Icons.expand_more,
              size: 20,
            ),
            label: Text(
              isExpanded
                  ? 'Recolher OS ($ordersCount)'
                  : 'Ver todas as OS ($ordersCount)',
            ),
          ),
        ),
      ],
    );
  }
}

class _ExpandedOrdersList extends StatelessWidget {
  final List<ProtoServiceOrder> orders;
  final DateTime referenceDate;

  const _ExpandedOrdersList({
    required this.orders,
    required this.referenceDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Histórico completo de OS (${orders.length})',
            style: WsTextStyles.h5,
          ),
          const SizedBox(height: 8),
          ...orders.map(
            (order) => _ServiceOrderHistoryItem(
              order: order,
              withinWarranty: order.isWithinWarrantyAt(referenceDate),
              onTap: () => WsNavigator.pushOnda2OrderDetails(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceOrderHistoryItem extends StatelessWidget {
  final ProtoServiceOrder order;
  final bool withinWarranty;
  final VoidCallback onTap;

  const _ServiceOrderHistoryItem({
    required this.order,
    required this.withinWarranty,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        identifier: 'proto.customerDevices.orderItem.${order.orderNumber}',
        button: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8),
              hoverColor: WsColors.primary.withAlpha(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '#${order.orderNumber}',
                                style: WsTextStyles.h5,
                              ),
                              StatusCell(
                                status: order.status,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                  horizontal: 10,
                                ),
                              ),
                              UrgencyChip(hasUrgency: order.hasUrgency),
                              RevisionChip(revision: order.isRevision),
                              if (withinWarranty)
                                Text(
                                  'Garantia ${order.warrantyDays}d ativa',
                                  style: WsTextStyles.caption.copyWith(
                                    color: Colors.green.shade800,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              Text(
                                order.totalValue.toBrCurrency,
                                style: WsTextStyles.h5.copyWith(
                                  color: Colors.teal.shade800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: Colors.black45,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(order.problem, style: WsTextStyles.body2),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Entrada: ${order.entryDate.formatDate()}',
                          style: WsTextStyles.caption.copyWith(
                            color: Colors.black54,
                          ),
                        ),
                        if (order.departureDate != null)
                          Text(
                            'Saída: ${order.departureDate!.formatDate()}',
                            style: WsTextStyles.caption.copyWith(
                              color: Colors.black54,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
