import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';

class RecentOrdersSection extends StatelessWidget {
  final List<ServiceOrderSummary> orders;
  final void Function(ServiceOrderSummary order) onOrderTap;
  final VoidCallback onViewAllTap;

  const RecentOrdersSection({
    super.key,
    required this.orders,
    required this.onOrderTap,
    required this.onViewAllTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.md,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('OS recentes', style: WsTextStyles.sectionTitle),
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
        if (orders.isEmpty)
          const EmptyListWidget(message: 'Nenhuma ordem de serviço recente.')
        else
          for (final order in orders)
            OrderStatusStripeCard.fromSummary(
              order: order,
              semanticsId: 'home.recentOrder.${order.id}',
              onTap: () => onOrderTap(order),
            ),
      ],
    );
  }
}
