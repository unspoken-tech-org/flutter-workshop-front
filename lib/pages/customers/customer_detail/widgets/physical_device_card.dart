import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';

class PhysicalDeviceCard extends StatelessWidget {
  final CustomerDeviceSummary device;
  final bool isExpanded;
  final bool isLoadingOrders;
  final List<CustomerDeviceOrderSummary>? expandedOrders;
  final VoidCallback onToggleExpand;
  final VoidCallback onNewOrder;
  final VoidCallback onAddSimilar;

  const PhysicalDeviceCard({
    super.key,
    required this.device,
    required this.isExpanded,
    this.isLoadingOrders = false,
    this.expandedOrders,
    required this.onToggleExpand,
    required this.onNewOrder,
    required this.onAddSimilar,
  });

  @override
  Widget build(BuildContext context) {
    final latestOrder = device.lastOrder;
    final withinWarranty = device.inWarranty == true;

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
                  'customerDetail.device.${device.id}.lastOrder.${latestOrder.id}',
              orderNumber: latestOrder.id,
              status: latestOrder.status,
              problem: latestOrder.problem,
              entryDate: latestOrder.entryDate,
              departureDate: latestOrder.departureDate,
              value: latestOrder.serviceValue + latestOrder.budgetFee,
              hasUrgency: latestOrder.urgency,
              isRevision: latestOrder.revision,
              onTap: () => unawaited(
                WsNavigator.pushServiceOrderDetails(context, latestOrder.id),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          _PhysicalDeviceActionsRow(
            device: device,
            ordersCount: device.orderCount,
            isExpanded: isExpanded,
            onNewOrder: onNewOrder,
            onAddSimilar: onAddSimilar,
            onToggleExpand: onToggleExpand,
          ),
          if (isExpanded) ...[
            const SizedBox(height: 12),
            if (isLoadingOrders)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (expandedOrders != null && expandedOrders!.isNotEmpty)
              _ExpandedOrdersList(orders: expandedOrders!)
            else if (latestOrder != null)
              _ExpandedOrdersList(orders: [latestOrder]),
          ],
        ],
      ),
    );
  }
}

class _PhysicalDeviceCardHeader extends StatelessWidget {
  final CustomerDeviceSummary device;
  final bool withinWarranty;

  const _PhysicalDeviceCardHeader({
    required this.device,
    required this.withinWarranty,
  });

  @override
  Widget build(BuildContext context) {
    final colorsText = device.colors.map((c) => c.name).join('/');
    final title = colorsText.isEmpty
        ? device.displayName
        : '${device.displayName} ($colorsText)';

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        WsDeviceCodeBadge(code: device.code),
        Text(title, style: WsTextStyles.h3),
        if (device.disposed)
          Semantics(
            identifier: 'customerDetail.device.${device.code}.disposedBadge',
            container: true,
            child: Container(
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
          ),
        if (device.hasOpenOrder)
          Semantics(
            identifier: 'customerDetail.device.${device.code}.openOrderBadge',
            container: true,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Text(
                device.openOrderId != null
                    ? 'Na oficina (OS #${device.openOrderId})'
                    : 'Na oficina',
                style: WsTextStyles.caption.copyWith(
                  color: Colors.amber.shade900,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        if (device.warrantyUntil != null)
          WsWarrantyBadge(
            label: withinWarranty
                ? 'Garantia até ${device.warrantyUntil!.formatDate()}'
                : 'Garantia vencida em ${device.warrantyUntil!.formatDate()}',
            expired: !withinWarranty,
          )
        else if (withinWarranty)
          const WsWarrantyBadge(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.blueGrey.shade50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${device.orderCount} OS',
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
  final CustomerDeviceSummary device;

  const _PhysicalDeviceMetadata({required this.device});

  @override
  Widget build(BuildContext context) {
    final hasLabel = device.label != null && device.label!.trim().isNotEmpty;
    final hasSerial =
        device.serialNumber != null && device.serialNumber!.trim().isNotEmpty;
    final hasNotes =
        device.physicalNotes != null && device.physicalNotes!.trim().isNotEmpty;

    if (!hasLabel && !hasSerial && !hasNotes) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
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
  final CustomerDeviceSummary device;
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
    final hasOpenOrder = device.hasOpenOrder;
    final openOrderId = device.openOrderId;
    final isDisposed = device.disposed;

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
                identifier: 'customerDetail.device.$deviceCode.newOrder',
                button: true,
                child: Tooltip(
                  message: hasOpenOrder
                      ? 'Bloqueado: já existe uma OS em aberto${openOrderId != null ? ' (#$openOrderId)' : ''} para este aparelho'
                      : 'Abrir uma nova OS para este aparelho',
                  child: FilledButton.icon(
                    onPressed: !hasOpenOrder ? onNewOrder : null,
                    icon: Icon(
                      !hasOpenOrder ? Icons.add : Icons.lock_outline,
                      size: 18,
                    ),
                    label: const Text('Nova OS'),
                  ),
                ),
              ),
            if (!isDisposed && hasOpenOrder && openOrderId != null)
              Semantics(
                identifier: 'customerDetail.device.$deviceCode.openOrderLink',
                button: true,
                child: OutlinedButton.icon(
                  onPressed: () => unawaited(
                    WsNavigator.pushServiceOrderDetails(context, openOrderId),
                  ),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: Text('Ver OS #$openOrderId'),
                ),
              ),
            Semantics(
              identifier: 'customerDetail.device.$deviceCode.addSimilar',
              button: true,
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
        if (ordersCount > 0)
          Semantics(
            identifier: 'customerDetail.device.$deviceCode.toggleExpand',
            button: true,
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
  final List<CustomerDeviceOrderSummary> orders;

  const _ExpandedOrdersList({required this.orders});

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
              semanticsId: 'customerDetail.orderItem.${order.id}',
              orderNumber: order.id,
              status: order.status,
              problem: order.problem,
              entryDate: order.entryDate,
              departureDate: order.departureDate,
              value: order.serviceValue + order.budgetFee,
              hasUrgency: order.urgency,
              isRevision: order.revision,
              extraBadges: [
                if (order.inWarranty == true)
                  OrderCardBadge(
                    icon: Icons.verified_user_outlined,
                    label: order.warrantyDays != null
                        ? 'Garantia ${order.warrantyDays}d ativa'
                        : 'Garantia ativa',
                    background: Colors.green.shade50,
                    foreground: Colors.green.shade800,
                  ),
              ],
              onTap: () => unawaited(
                WsNavigator.pushServiceOrderDetails(context, order.id),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
