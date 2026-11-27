import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/status_cell.dart';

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
    return ListView.separated(
      padding: const EdgeInsets.all(4),
      itemCount: history.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = history[index];
        final isExpanded = expandedOrderIds.contains(item.orderId);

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
              child: Semantics(
                identifier: 'proto.orderDetails.historyItem.${item.orderId}',
                child: HoverableCard(
                  onTap: () => onToggleExpand(item.orderId),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              Text(
                                'OS-${item.orderId}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: WsColors.textPrimary,
                                ),
                              ),
                              StatusCell(
                                status: item.status,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                  horizontal: 10,
                                ),
                              ),
                              if (item.isRevision)
                                const _MiniBadge(
                                  icon: Icons.history,
                                  label: 'Revisão',
                                  bg: Color(0xFFFEF2F2),
                                  fg: Color(0xFFB91C1C),
                                ),
                              if (item.originOrderId != null)
                                _MiniBadge(
                                  icon: Icons.link,
                                  label: 'Origem OS-${item.originOrderId}',
                                  bg: WsColors.primaryTint,
                                  fg: WsColors.primary,
                                ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: [
                              Text(
                                item.serviceValue.toBrCurrency,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: WsColors.primaryDark,
                                ),
                              ),
                              Icon(
                                isExpanded
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                size: 20,
                                color: WsColors.textSecondary,
                              ),
                            ],
                          ),
                        ],
                      ),
                      Text(
                        item.problem,
                        maxLines: isExpanded ? 4 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: WsColors.textPrimary,
                        ),
                      ),
                      if (isExpanded) ...[
                        const Divider(color: WsColors.border, height: 1),
                        Container(
                          width: double.infinity,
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
                                  if (item.departureDate != null)
                                    _HistoryMetaChip(
                                      icon: Icons.event_available_outlined,
                                      text:
                                          'Saída: ${BrFormat.date(item.departureDate!)}',
                                    ),
                                  if (item.warrantyDays != null &&
                                      item.warrantyDays! > 0)
                                    _HistoryMetaChip(
                                      icon: Icons.verified_user_outlined,
                                      text:
                                          'Garantia: ${item.warrantyDays} dias',
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Semantics(
                            identifier:
                                'proto.orderDetails.historyItem.${item.orderId}.open',
                            child: OutlinedButton.icon(
                              onPressed: () => onTapOrder(item.orderId),
                              icon: const Icon(Icons.open_in_new, size: 15),
                              label: const Text('Abrir OS'),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  const _MiniBadge({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(icon, size: 12, color: fg),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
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
