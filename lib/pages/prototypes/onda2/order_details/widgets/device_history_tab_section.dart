import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/cards_catalog/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';

/// Aba "Histórico do Aparelho" — Versão B (Cronológica Expandível) oficial:
/// marco de data lateral (Mês/Ano) + cards compactos `HoverableCard` com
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
            Text(
              'Histórico cronológico do aparelho (${widget.physicalDeviceCode})',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: WsColors.textSecondary,
              ),
            ),
            Text(
              '${widget.history.length} OS anteriores',
              style: const TextStyle(
                fontSize: 12,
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
    return ListView.separated(
      padding: const EdgeInsets.all(4),
      itemCount: history.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = history[index];
        return DeviceHistoryOrderCard(
          item: item,
          isExpanded: expandedOrderIds.contains(item.orderId),
          onToggleExpand: onToggleExpand,
          onTapOrder: onTapOrder,
        );
      },
    );
  }
}

/// Card de uma OS anterior do aparelho (aba "Histórico do Aparelho"), com o
/// marco de data lateral (Mês/Ano).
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

  static const _months = [
    'Jan',
    'Fev',
    'Mar',
    'Abr',
    'Mai',
    'Jun',
    'Jul',
    'Ago',
    'Set',
    'Out',
    'Nov',
    'Dez',
  ];

  String _formatMonthYear(DateTime date) {
    return '${_months[date.month - 1]}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        SizedBox(
          width: 78,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 2,
              children: [
                Text(
                  _formatMonthYear(item.entryDate),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: WsColors.primaryDark,
                  ),
                ),
                Text(
                  BrFormat.date(item.entryDate),
                  style: const TextStyle(
                    fontSize: 11,
                    color: WsColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: OrderStatusStripeCard(
            semanticsId: 'proto.orderDetails.historyItem.${item.orderId}',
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
          ),
        ),
      ],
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
                style: const TextStyle(
                  fontSize: 13,
                  color: WsColors.textPrimary,
                ),
              ),
              if ((item.observation ?? '').isNotEmpty)
                Text(
                  'Observação: ${item.observation}',
                  style: const TextStyle(
                    fontSize: 12,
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
            identifier: 'proto.orderDetails.historyItem.${item.orderId}.open',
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
        Text(
          text,
          style: const TextStyle(fontSize: 12, color: WsColors.textSecondary),
        ),
      ],
    );
  }
}
