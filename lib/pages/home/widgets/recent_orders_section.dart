import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';

class RecentOrdersSection extends StatelessWidget {
  final List<ServiceOrderSummary> orders;
  final void Function(ServiceOrderSummary order) onOrderTap;

  const RecentOrdersSection({
    super.key,
    required this.orders,
    required this.onOrderTap,
    required this.onViewAllTap,
  });

  final VoidCallback onViewAllTap;

  @override
  Widget build(BuildContext context) {
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'OS Recentes',
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.cardTitle,
                ),
              ),
              Semantics(
                identifier: 'home.viewAllOrders',
                button: true,
                child: TextButton(
                  onPressed: onViewAllTap,
                  child: const Text('Ver todas'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (orders.isEmpty)
            const EmptyListWidget(message: 'Nenhuma OS recente encontrada')
          else
            Column(
              spacing: 10,
              children: orders
                  .map(
                    (order) => OrderStatusStripeCard.fromSummary(
                      order: order,
                      semanticsId: 'home.recentOrder.${order.id}',
                      onTap: () => onOrderTap(order),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}
