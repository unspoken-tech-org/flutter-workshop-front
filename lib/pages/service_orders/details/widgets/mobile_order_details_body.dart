import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_header_and_device_card.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_operational_sections.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/mobile_order_summary_cards.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Layout mobile (< 800px) de Detalhes da OS, na ordem de uso na bancada:
/// avisos, aparelho, diagnóstico, cliente, fotos, dados da OS (com "Mais
/// detalhes" recolhido), Pagamentos, as 3 abas e o rodapé "Editar OS".
///
/// A edição é outra tela ([MobileOrderEditView]); o layout desktop (>= 800px)
/// fica em [_OrderDetailsBody], no arquivo da página.
class MobileOrderDetailsBody extends StatefulWidget {
  final OrderDetailsViewData data;
  final OperationalAlerts? operationalAlerts;
  final ScrollController scrollController;

  /// Faixas do topo: OS encerrada e falha do WhatsApp automático.
  final List<Widget> banners;
  final Widget deviceCard;
  final Widget customerCard;
  final Widget photosCard;
  final Widget paymentsCard;
  final Widget tabsSection;
  final VoidCallback onStartEditing;
  final ValueChanged<DateTime> onUpdateDepartureDate;
  final VoidCallback onEditAccessories;

  const MobileOrderDetailsBody({
    super.key,
    required this.data,
    this.operationalAlerts,
    required this.scrollController,
    this.banners = const [],
    required this.deviceCard,
    required this.customerCard,
    required this.photosCard,
    required this.paymentsCard,
    required this.tabsSection,
    required this.onStartEditing,
    required this.onUpdateDepartureDate,
    required this.onEditAccessories,
  });

  @override
  State<MobileOrderDetailsBody> createState() => _MobileOrderDetailsBodyState();
}

class _MobileOrderDetailsBodyState extends State<MobileOrderDetailsBody> {
  bool _moreDetailsExpanded = false;

  Future<void> _pickDepartureDate() async {
    final dc = widget.data.deviceCustomer;
    final current = dc.departureDate;
    if (!dc.isClosed || current == null) return;

    final entry = DateTime(
      dc.entryDate.year,
      dc.entryDate.month,
      dc.entryDate.day,
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final nextEntry = widget.data.nextOrderEntryDate;
    final maxByNext = nextEntry == null
        ? today
        : DateTime(nextEntry.year, nextEntry.month, nextEntry.day);
    final lastDate = maxByNext.isBefore(today) ? maxByNext : today;
    final safeLast = lastDate.isBefore(entry) ? entry : lastDate;

    var initial = DateTime(current.year, current.month, current.day);
    if (initial.isBefore(entry)) initial = entry;
    if (initial.isAfter(safeLast)) initial = safeLast;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: entry,
      lastDate: safeLast,
      helpText: 'Corrigir data de saída',
      cancelText: 'Cancelar',
      confirmText: 'Salvar data',
    );
    if (picked == null || !mounted) return;
    // Mesmo dia: nada a corrigir.
    if (picked.isSameCalendarDay(current)) return;
    // Dia escolhido com a hora original da saída, limitada à entrada e à
    // entrada da próxima OS (a API aceita igualdade nos dois limites).
    var next = current.onCalendarDayOf(picked);
    if (next.isBefore(dc.entryDate)) next = dc.entryDate;
    if (nextEntry != null && next.isAfter(nextEntry)) next = nextEntry;
    widget.onUpdateDepartureDate(next);
  }

  @override
  Widget build(BuildContext context) {
    final isClosed = widget.data.deviceCustomer.isClosed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          // OS encerrada não tem rodapé: a rolagem aplica o recuo da barra do
          // Android.
          child: SafeArea(
            top: false,
            bottom: isClosed,
            child: SingleChildScrollView(
              controller: widget.scrollController,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  ...widget.banners,
                  widget.deviceCard,
                  MobileOrderDiagnosisCard(data: widget.data),
                  widget.customerCard,
                  widget.photosCard,
                  OrderSectionCard(
                    icon: Symbols.assignment,
                    title: 'Dados da OS',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _OrderFacts(data: widget.data),
                        const SizedBox(height: 12),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: WsColors.border,
                        ),
                        _MoreDetailsToggle(
                          expanded: _moreDetailsExpanded,
                          onTap: () => setState(
                            () => _moreDetailsExpanded = !_moreDetailsExpanded,
                          ),
                        ),
                        if (_moreDetailsExpanded)
                          _MoreDetails(
                            data: widget.data,
                            operationalAlerts: widget.operationalAlerts,
                            onPickDepartureDate: _pickDepartureDate,
                            onEditAccessories: widget.onEditAccessories,
                          ),
                      ],
                    ),
                  ),
                  widget.paymentsCard,
                  widget.tabsSection,
                ],
              ),
            ),
          ),
        ),
        if (!isClosed) _MobileFooter(onEdit: widget.onStartEditing),
      ],
    );
  }
}

/// Entrada, garantia, técnico e valor sempre à vista.
class _OrderFacts extends StatelessWidget {
  final OrderDetailsViewData data;

  const _OrderFacts({required this.data});

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final days = data.warrantyDays;
    final value = dc.serviceValue ?? Money.zero;
    final rows = [
      [
        OrderReadValue(
          label: 'Data de entrada',
          value: dc.entryDate.formatDate(),
          mono: true,
        ),
        OrderReadValue(
          label: 'Garantia',
          value: days == null || days <= 0
              ? ''
              : '$days dia${days == 1 ? '' : 's'}',
          emptyText: 'Sem garantia',
          mono: true,
        ),
      ],
      [
        OrderReadValue(
          label: 'Técnico',
          value: (dc.technicianName ?? '').capitalizeAllWords,
          emptyText: 'Sem técnico',
        ),
        if (dc.revision)
          const OrderReadValue(label: 'Valor do serviço', value: 'Sem cobrança')
        else
          OrderReadValue(
            label: 'Valor do serviço',
            value: value.isZero ? '' : value.toBrCurrency,
            emptyText: 'Sem valor',
            mono: true,
          ),
      ],
    ];
    return Column(
      spacing: 12,
      children: [
        for (final row in rows)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [for (final fact in row) Expanded(child: fact)],
          ),
      ],
    );
  }
}

class _MoreDetailsToggle extends StatelessWidget {
  final bool expanded;
  final VoidCallback onTap;

  const _MoreDetailsToggle({required this.expanded, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'orderDetails.moreDetails.toggle',
      button: true,
      expanded: expanded,
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  'Mais detalhes da OS',
                  style: WsTextStyles.bodySm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: WsColors.textPrimary,
                  ),
                ),
              ),
              Icon(
                expanded ? Symbols.expand_less : Symbols.expand_more,
                size: 20,
                color: WsColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O que não está nos dados à vista: acessórios, validade da garantia, saída,
/// taxa de orçamento, observações e ciclo médio.
class _MoreDetails extends StatelessWidget {
  final OrderDetailsViewData data;
  final OperationalAlerts? operationalAlerts;
  final VoidCallback onPickDepartureDate;
  final VoidCallback onEditAccessories;

  const _MoreDetails({
    required this.data,
    required this.operationalAlerts,
    required this.onPickDepartureDate,
    required this.onEditAccessories,
  });

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final departure = dc.departureDate;
    final budgetFee = dc.budgetFee ?? Money.zero;
    final alerts = operationalAlerts;
    final deviceType = data.physicalDevice.typeName;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          OrderWarrantyAndAccessoriesSection(
            data: data,
            canEditAccessories: !dc.isClosed,
            onEditAccessories: onEditAccessories,
          ),
          if (departure != null)
            dc.isClosed
                ? OrderClickableDepartureDate(
                    date: departure,
                    onTap: onPickDepartureDate,
                  )
                : OrderReadValue(
                    label: 'Data de saída',
                    value: departure.formatDate(),
                    mono: true,
                  ),
          if (dc.revision)
            const OrderRevisionNoChargeNotice()
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                OrderReadValue(
                  label: 'Taxa de orçamento',
                  value: budgetFee.toBrCurrency,
                  mono: true,
                ),
                if (budgetFee.isPositive)
                  OrderBudgetFeePill(collected: dc.computedBudgetFeeCollected),
              ],
            ),
          OrderReadValue(
            label: 'Observações',
            value: dc.observation,
            emptyText: 'Sem observações',
          ),
          if (alerts != null)
            OrderDeviceCycleNote(
              deviceTypeName: deviceType,
              average: alerts.forDeviceType(deviceType),
            ),
        ],
      ),
    );
  }
}

/// Rodapé fixo do mobile: "Editar OS" (a edição tem tela própria).
class _MobileFooter extends StatelessWidget {
  final VoidCallback onEdit;

  const _MobileFooter({required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: WsColors.surface,
        border: Border(top: BorderSide(color: WsColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: Semantics(
          identifier: 'orderDetails.edit',
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onEdit,
              style: FilledButton.styleFrom(
                backgroundColor: WsColors.primary,
                foregroundColor: WsColors.onPrimary,
                minimumSize: const Size.fromHeight(48),
                textStyle: WsTextStyles.bodyMd.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              icon: const Icon(Symbols.edit, size: 18),
              label: const Text('Editar OS'),
            ),
          ),
        ),
      ),
    );
  }
}
