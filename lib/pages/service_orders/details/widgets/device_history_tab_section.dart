import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/ws_timeline.dart';

/// Aba "Histórico do Aparelho": timeline com data/hora de entrada à esquerda
/// (mesmo modelo da aba Contatos) + cards compactos `HoverableCard` com
/// expansão inline para diagnóstico/observação/técnico/garantia e botão "Abrir OS".
class DeviceHistoryTabSection extends StatefulWidget {
  final String physicalDeviceCode;
  final List<DeviceOrderHistoryItem> history;
  final ValueChanged<int> onTapOrder;

  const DeviceHistoryTabSection({
    super.key,
    required this.physicalDeviceCode,
    required this.history,
    required this.onTapOrder,
  });

  @override
  State<DeviceHistoryTabSection> createState() =>
      _DeviceHistoryTabSectionState();
}

class _DeviceHistoryTabSectionState extends State<DeviceHistoryTabSection> {
  final Set<int> _expandedOrderIds = {};

  void _toggleExpand(int orderId) {
    setState(() {
      if (_expandedOrderIds.contains(orderId)) {
        _expandedOrderIds.remove(orderId);
      } else {
        _expandedOrderIds.add(orderId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'Histórico cronológico do aparelho (${widget.physicalDeviceCode})',
                overflow: TextOverflow.ellipsis,
                style: WsTextStyles.fieldLabel.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ),
            Text(
              '${widget.history.length} OS anteriores',
              style: WsTextStyles.caption.copyWith(
                color: WsColors.textSecondary,
              ),
            ),
          ],
        ),
        Expanded(
          child: widget.history.isEmpty
              ? EmptyListWidget(
                  message:
                      'Nenhuma OS anterior registrada para ${widget.physicalDeviceCode}',
                )
              : _HistoryExpandableChronologyView(
                  history: widget.history,
                  expandedOrderIds: _expandedOrderIds,
                  onToggleExpand: _toggleExpand,
                  onTapOrder: widget.onTapOrder,
                ),
        ),
      ],
    );
  }
}

class _HistoryExpandableChronologyView extends StatelessWidget {
  final List<DeviceOrderHistoryItem> history;
  final Set<int> expandedOrderIds;
  final ValueChanged<int> onToggleExpand;
  final ValueChanged<int> onTapOrder;

  const _HistoryExpandableChronologyView({
    required this.history,
    required this.expandedOrderIds,
    required this.onToggleExpand,
    required this.onTapOrder,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(4),
      itemCount: history.length,
      itemBuilder: (context, index) {
        final item = history[index];
        final (_, stripe, _) = item.status.colors;
        return WsTimelineRow(
          date: item.entryDate,
          dotColor: stripe,
          isLast: index == history.length - 1,
          child: DeviceHistoryOrderCard(
            item: item,
            isExpanded: expandedOrderIds.contains(item.orderId),
            onToggleExpand: onToggleExpand,
            onTapOrder: onTapOrder,
          ),
        );
      },
    );
  }
}

/// Card de uma OS anterior do aparelho (aba "Histórico do Aparelho").
class DeviceHistoryOrderCard extends StatelessWidget {
  final DeviceOrderHistoryItem item;
  final bool isExpanded;
  final ValueChanged<int> onToggleExpand;
  final ValueChanged<int> onTapOrder;

  const DeviceHistoryOrderCard({
    super.key,
    required this.item,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onTapOrder,
  });

  @override
  Widget build(BuildContext context) {
    return OrderStatusStripeCard(
      semanticsId: 'orderDetails.historyItem.${item.orderId}',
      orderNumber: item.orderId,
      status: item.status,
      problem: item.problem,
      entryDate: item.entryDate,
      departureDate: item.departureDate,
      value: item.serviceValue,
      hasUrgency: item.hasUrgency,
      isRevision: item.isRevision,
      problemMaxLines: isExpanded ? 4 : 1,
      extraBadges: [
        if (item.originOrderId != null)
          OrderCardBadge(
            icon: Icons.link,
            label: 'Origem OS-${item.originOrderId}',
            background: WsColors.primaryTint,
            foreground: WsColors.primary,
          ),
      ],
      trailing: Icon(
        isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
        size: 20,
        color: WsColors.textSecondary,
      ),
      expandedContent: isExpanded
          ? _HistoryExpandedDetails(item: item, onTapOrder: onTapOrder)
          : null,
      onTap: () => onToggleExpand(item.orderId),
    );
  }
}

class _HistoryExpandedDetails extends StatelessWidget {
  final DeviceOrderHistoryItem item;
  final ValueChanged<int> onTapOrder;

  const _HistoryExpandedDetails({required this.item, required this.onTapOrder});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: WsColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Text(
                'Diagnóstico: ${item.diagnosis}',
                style: WsTextStyles.bodySmall.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              if ((item.observation ?? '').isNotEmpty)
                Text(
                  'Observação: ${item.observation}',
                  style: WsTextStyles.caption.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  _HistoryMetaChip(
                    icon: Icons.engineering_outlined,
                    text: 'Técnico: ${item.technicianName}',
                  ),
                  if (item.warrantyDays != null && item.warrantyDays! > 0)
                    _HistoryMetaChip(
                      icon: Icons.verified_user_outlined,
                      text: 'Garantia: ${item.warrantyDays} dias',
                    ),
                ],
              ),
            ],
          ),
        ),
        // A18: botão "Abrir OS" alinhado à esquerda.
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            identifier: 'orderDetails.historyItem.${item.orderId}.open',
            child: OutlinedButton.icon(
              onPressed: () => onTapOrder(item.orderId),
              icon: const Icon(Icons.open_in_new, size: 15),
              label: const Text('Abrir OS'),
            ),
          ),
        ),
      ],
    );
  }
}

class _HistoryMetaChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _HistoryMetaChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(icon, size: 13, color: WsColors.textSecondary),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: WsTextStyles.caption.copyWith(color: WsColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
