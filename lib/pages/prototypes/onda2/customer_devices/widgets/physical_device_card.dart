import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/cards_catalog/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_mock_data.dart';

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

    return WsCard(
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
            OrderStatusCompactCard(
              semanticsId:
                  'proto.customerDevices.latestOrder.${latestOrder.orderNumber}',
              orderNumber: latestOrder.orderNumber,
              status: latestOrder.status,
              problem: latestOrder.problem,
              entryDate: latestOrder.entryDate,
              departureDate: latestOrder.departureDate,
              value: latestOrder.totalValue,
              hasUrgency: latestOrder.hasUrgency,
              isRevision: latestOrder.isRevision,
              onTap: () => WsNavigator.pushOnda2OrderDetails(context),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          _PhysicalDeviceActionsRow(
            device: device,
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
        WsDeviceCodeBadge(code: device.code),
        Text('${device.fullTitle} (${device.colors})', style: WsTextStyles.h3),
        if (device.isDisposed)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Text(
              'Descartado',
              style: WsTextStyles.caption.copyWith(
                color: Colors.red.shade800,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (withinWarranty) const WsWarrantyBadge(),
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
    final hasLabel = device.label != null && device.label!.isNotEmpty;
    final hasSerial =
        device.serialNumber != null && device.serialNumber!.isNotEmpty;
    final hasNotes =
        device.physicalNotes != null && device.physicalNotes!.isNotEmpty;

    if (!hasLabel && !hasSerial && !hasNotes) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        // Identificação no mesmo formato do card de aparelho da Nova OS (A4).
        if (hasLabel)
          Row(
            spacing: 6,
            children: [
              Icon(Icons.label_outline, size: 16, color: Colors.amber.shade800),
              Expanded(
                child: Text(
                  'Identificação: ${device.label}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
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

class _PhysicalDeviceActionsRow extends StatelessWidget {
  final ProtoPhysicalDevice device;
  final int ordersCount;
  final bool isExpanded;
  final VoidCallback onNewOrder;
  final VoidCallback onAddSimilar;
  final VoidCallback onToggleExpand;

  const _PhysicalDeviceActionsRow({
    required this.device,
    required this.ordersCount,
    required this.isExpanded,
    required this.onNewOrder,
    required this.onAddSimilar,
    required this.onToggleExpand,
  });

  @override
  Widget build(BuildContext context) {
    final deviceCode = device.code;
    final openOrder = device.openOrder;
    final isDisposed = device.isDisposed;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (!isDisposed)
              Semantics(
                identifier: 'proto.customerDevices.newOrder.$deviceCode',
                child: Tooltip(
                  message: openOrder != null
                      ? 'Bloqueado: já existe uma OS em aberto (#${openOrder.orderNumber}) para este aparelho'
                      : 'Abrir uma nova OS para este aparelho',
                  child: FilledButton.icon(
                    onPressed: openOrder == null ? onNewOrder : null,
                    icon: Icon(
                      openOrder == null ? Icons.add : Icons.lock_outline,
                      size: 18,
                    ),
                    label: const Text('Nova OS'),
                  ),
                ),
              ),
            if (!isDisposed && openOrder != null)
              Semantics(
                identifier: 'proto.customerDevices.openOrderLink.$deviceCode',
                child: OutlinedButton.icon(
                  onPressed: () => WsNavigator.pushOnda2OrderDetails(context),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: Text('Ver OS #${openOrder.orderNumber}'),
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
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Histórico completo de OS (${orders.length})',
            style: WsTextStyles.h5,
          ),
          for (final order in orders) ...[
            const SizedBox(height: 8),
            OrderStatusStripeCard(
              semanticsId:
                  'proto.customerDevices.orderItem.${order.orderNumber}',
              orderNumber: order.orderNumber,
              status: order.status,
              problem: order.problem,
              entryDate: order.entryDate,
              departureDate: order.departureDate,
              value: order.totalValue,
              hasUrgency: order.hasUrgency,
              isRevision: order.isRevision,
              extraBadges: [
                if (order.isWithinWarrantyAt(referenceDate))
                  OrderCardBadge(
                    icon: Icons.verified_user_outlined,
                    label: 'Garantia ${order.warrantyDays}d ativa',
                    background: Colors.green.shade50,
                    foreground: Colors.green.shade800,
                  ),
              ],
              onTap: () => WsNavigator.pushOnda2OrderDetails(context),
            ),
          ],
        ],
      ),
    );
  }
}
