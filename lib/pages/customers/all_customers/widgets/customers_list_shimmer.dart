import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/widgets/customer_card_shimmer.dart';

class CustomersListShimmer extends StatelessWidget {
  const CustomersListShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: 10,
      padding: const EdgeInsets.only(bottom: WsSpacing.xl),
      itemBuilder: (context, index) => const CustomerCardShimmer(),
      separatorBuilder: (context, index) => const SizedBox(height: 12),
    );
  }
}
