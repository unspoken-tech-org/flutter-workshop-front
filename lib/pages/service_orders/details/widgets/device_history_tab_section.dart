import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/service_order/ws_order_card.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/ws_timeline.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Aba "Histórico do Aparelho": timeline com data/hora de entrada à esquerda +
/// cards padrão de OS ([WsOrderCard]) com expansão inline para diagnóstico,
/// observação, técnico, garantia e botão "Abrir OS".
class DeviceHistoryTabSection extends StatefulWidget {
  final String physicalDeviceCode;
  final List<DeviceOrderHistoryItem> history;
  final ValueChanged<int> onTapOrder;

  /// Layout compacto do mobile: cards em largura total, sem a coluna de data
  /// da timeline (as datas já aparecem em mono no rodapé do card padrão).
  final bool compact;

  const DeviceHistoryTabSection({
    super.key,
    required this.physicalDeviceCode,
    required this.history,
    required this.onTapOrder,
    this.compact = false,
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
      spacing: 16,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Histórico cronológico do aparelho ('),
                  TextSpan(
                    text: widget.physicalDeviceCode,
                    style: WsTextStyles.titleSm.copyWith(
                      fontFamily: WsFonts.mono,
                      color: WsColors.textPrimary,
                    ),
                  ),
                  const TextSpan(text: ')'),
                ],
              ),
              style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
            ),
            Text(
              '${widget.history.length} OS anteriores',
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
            ),
          ],
        ),
        if (widget.history.isEmpty)
          EmptyListWidget(
            message:
                'Nenhuma OS anterior registrada para ${widget.physicalDeviceCode}',
          )
        else if (widget.compact)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              for (final item in widget.history)
                DeviceHistoryOrderCard(
                  item: item,
                  isExpanded: _expandedOrderIds.contains(item.orderId),
                  onToggleExpand: _toggleExpand,
                  onTapOrder: widget.onTapOrder,
                ),
            ],
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < widget.history.length; i++)
                Builder(
                  builder: (context) {
                    final item = widget.history[i];
                    return WsTimelineRow(
                      date: item.entryDate,
                      dotColor: WsStatusBadge.colorsFor(item.status).foreground,
                      isLast: i == widget.history.length - 1,
                      child: DeviceHistoryOrderCard(
                        item: item,
                        isExpanded: _expandedOrderIds.contains(item.orderId),
                        onToggleExpand: _toggleExpand,
                        onTapOrder: widget.onTapOrder,
                      ),
                    );
                  },
                ),
            ],
          ),
      ],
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
    return WsOrderCard(
      semanticsId: 'orderDetails.historyItem.${item.orderId}',
      orderNumber: item.orderId,
      status: item.status,
      problem: item.problem,
      problemMaxLines: isExpanded ? 4 : 1,
      entryDate: item.entryDate,
      departureDate: item.departureDate,
      hasUrgency: item.hasUrgency,
      isRevision: item.isRevision,
      trailingValue: item.serviceValue,
      showCustomer: false,
      showDevice: false,
      onTap: () => onToggleExpand(item.orderId),
      trailing: Icon(
        isExpanded ? Symbols.expand_less : Symbols.expand_more,
        size: 20,
        color: WsColors.textMuted,
      ),
      expandedContent: isExpanded
          ? _HistoryExpandedDetails(item: item, onTapOrder: onTapOrder)
          : null,
    );
  }
}

class _HistoryExpandedDetails extends StatelessWidget {
  final DeviceOrderHistoryItem item;
  final ValueChanged<int> onTapOrder;

  const _HistoryExpandedDetails({required this.item, required this.onTapOrder});

  @override
  Widget build(BuildContext context) {
    final diagnosis = item.diagnosis.trim();
    final observation = (item.observation ?? '').trim();
    final technician = item.technicianName.trim();
    final warrantyDays = item.warrantyDays;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        // A listagem resumida da API não traz o diagnóstico: sem valor, a
        // linha some em vez de afirmar que a OS não tem diagnóstico.
        if (diagnosis.isNotEmpty)
          _DetailLine(label: 'Diagnóstico: ', value: diagnosis),
        if (observation.isNotEmpty)
          _DetailLine(label: 'Observação: ', value: observation),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (technician.isNotEmpty)
                  _HistoryMetaChip(icon: Symbols.engineering, text: technician),
                if (warrantyDays != null && warrantyDays > 0)
                  _HistoryMetaChip(
                    icon: Symbols.verified_user,
                    text: 'Garantia: $warrantyDays dias',
                  ),
              ],
            ),
            Semantics(
              identifier: 'orderDetails.historyItem.${item.orderId}.open',
              child: OutlinedButton.icon(
                onPressed: () => onTapOrder(item.orderId),
                style: OutlinedButton.styleFrom(
                  foregroundColor: WsColors.primary,
                  backgroundColor: WsColors.surface,
                  side: const BorderSide(color: WsColors.border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: WsTextStyles.bodySm.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ).touchSafe(context),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Symbols.open_in_new, size: 16),
                label: const Text('Abrir OS'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;

  const _DetailLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: label,
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
          ),
          TextSpan(
            text: value,
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textPrimary),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.pill),
        border: Border.all(color: WsColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(icon, size: 14, color: WsColors.textMuted),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.labelMd.copyWith(
                fontWeight: FontWeight.w500,
                color: WsColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
