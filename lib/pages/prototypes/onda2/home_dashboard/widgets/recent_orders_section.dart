import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/widgets/service_order_list_card.dart';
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
    return Card(
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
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
                      (order) => ServiceOrderListCard(
                        order: order,
                        onTap: () => onOrderTap(order),
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}
