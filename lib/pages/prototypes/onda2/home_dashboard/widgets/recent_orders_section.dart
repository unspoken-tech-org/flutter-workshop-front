import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/cards_catalog/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';

class RecentOrdersSection extends StatelessWidget {
  final List<ServiceOrderListItemMock> orders;
  final void Function(ServiceOrderListItemMock order) onOrderTap;

  const RecentOrdersSection({
    super.key,
    required this.orders,
    required this.onOrderTap,
  });

  @override
  Widget build(BuildContext context) {
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'OS Recentes',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                    (order) => OrderStatusStripeCard.fromListItem(
                      order: order,
                      semanticsId:
                          'proto.home.recentOrder.${order.orderNumber}',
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
