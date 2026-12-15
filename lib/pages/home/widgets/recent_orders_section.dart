import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/service_order/ws_order_card.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:material_symbols_icons/symbols.dart';

class RecentOrdersSection extends StatelessWidget {
  final List<ServiceOrderSummary> orders;
  final void Function(ServiceOrderSummary order) onOrderTap;

  const RecentOrdersSection({
    super.key,
    required this.orders,
    required this.onOrderTap,
    required this.onViewAllTap,
    this.compact = false,
  });

  /// Layout compacto do celular: cards e espaçamentos menores.
  final bool compact;

  final VoidCallback onViewAllTap;

  static const double _twoColumnsBreakpoint = 520;

  Widget _card(ServiceOrderSummary order) {
    return WsOrderCard.fromSummary(
      order: order,
      semanticsId: 'home.recentOrder.${order.id}',
      onTap: () => onOrderTap(order),
      compact: compact,
    );
  }

  Widget _grid() {
    final rows = <Widget>[];
    for (var i = 0; i < orders.length; i += 2) {
      if (i + 1 < orders.length) {
        rows.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: compact ? WsSpacing.md : WsSpacing.lg,
              children: [
                Expanded(child: _card(orders[i])),
                Expanded(child: _card(orders[i + 1])),
              ],
            ),
          ),
        );
      } else {
        // O último card ímpar ocupa a linha inteira, como no Stitch.
        rows.add(_card(orders[i]));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: compact ? WsSpacing.md : WsSpacing.lg,
      children: rows,
    );
  }

  @override
  Widget build(BuildContext context) {
    final header = Row(
      spacing: WsSpacing.sm,
      children: [
        Expanded(
          child: Text(
            'OS Recentes',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: WsTextStyles.headlineMd.copyWith(
              color: WsColors.textPrimary,
            ),
          ),
        ),
        Semantics(
          identifier: 'home.viewAllOrders',
          button: true,
          child: TextButton.icon(
            onPressed: onViewAllTap,
            iconAlignment: IconAlignment.end,
            icon: const Icon(Symbols.arrow_forward, size: 16),
            label: const Text('Ver todas'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              iconSize: 16,
              textStyle: WsTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ).touchSafe(context),
          ),
        ),
      ],
    );

    final Widget body;
    if (orders.isEmpty) {
      body = const EmptyListWidget(message: 'Nenhuma OS recente encontrada');
    } else {
      body = LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < _twoColumnsBreakpoint) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: compact ? WsSpacing.md : WsSpacing.lg,
              children: [for (final order in orders) _card(order)],
            );
          }
          return _grid();
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: compact ? WsSpacing.md : WsSpacing.lg,
      children: [header, body],
    );
  }
}
