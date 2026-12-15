import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_header_and_device_card.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_operational_sections.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Layout mobile (< 800px) de Detalhes da OS em progressive disclosure:
/// card de resumo (status, cliente, aparelho e diagnóstico), "Mais detalhes
/// da OS" recolhido, Pagamentos e Fotos em acordeão, as 3 abas e o rodapé
/// fixo de edição.
///
/// O layout desktop (>= 800px) continua em [_OrderDetailsBody] no arquivo da
/// página, sem alterações.
class MobileOrderDetailsBody extends StatefulWidget {
  final OrderDetailsViewData data;
  final ScrollController scrollController;
  final bool isEditing;

  /// Parte superior do card de resumo (código, status, selos, cliente e
  /// aparelho), montada pela página com os callbacks da OS.
  final Widget summaryHeader;
  final Widget? closedBanner;
  final Widget paymentsCard;
  final Widget photosCard;
  final Widget tabsSection;
  final Key? mainCardKey;
  final VoidCallback onStartEditing;
  final VoidCallback onCancelEditing;
  final OrderSaveCallback onSave;
  final ValueChanged<DateTime> onUpdateDepartureDate;
  final VoidCallback onEditAccessories;

  const MobileOrderDetailsBody({
    super.key,
    required this.data,
    required this.scrollController,
    required this.isEditing,
    required this.summaryHeader,
    this.closedBanner,
    required this.paymentsCard,
    required this.photosCard,
    required this.tabsSection,
    this.mainCardKey,
    required this.onStartEditing,
    required this.onCancelEditing,
    required this.onSave,
    required this.onUpdateDepartureDate,
    required this.onEditAccessories,
  });

  @override
  State<MobileOrderDetailsBody> createState() => _MobileOrderDetailsBodyState();
}

class _MobileOrderDetailsBodyState extends State<MobileOrderDetailsBody> {
  final _formKey = GlobalKey<FormState>();
  bool _moreDetailsExpanded = false;

  late String _problem;
  late String _budget;
  late String _observation;
  int? _warrantyDays;
  late Money _budgetFee;
  late Money _serviceValue;
  String? _technicianName;
  late DateTime _entryDate;

  @override
  void initState() {
    super.initState();
    _syncFromProps();
  }

  @override
  void didUpdateWidget(covariant MobileOrderDetailsBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data ||
        (!widget.isEditing && oldWidget.isEditing)) {
      _syncFromProps();
    }
  }

  void _syncFromProps() {
    final dc = widget.data.deviceCustomer;
    _problem = dc.problem;
    _budget = dc.budget ?? '';
    _observation = dc.observation;
    _warrantyDays = widget.data.warrantyDays;
    _budgetFee = dc.budgetFee ?? Money.zero;
    _serviceValue = dc.serviceValue ?? Money.zero;
    _technicianName = dc.technicianName;
    _entryDate = dc.entryDate;
  }

  void _handleCancel() {
    _formKey.currentState?.reset();
    widget.onCancelEditing();
  }

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _formKey.currentState?.save();
    // Mesmo dia: não envia entryDate, para a API manter a hora original.
    // Dia diferente: dia escolhido com a hora original da entrada.
    final dc = widget.data.deviceCustomer;
    final originalEntry = dc.entryDate;
    // Valor igual ao exibido não é enviado: a API mantém o valor salvo.
    final originalFee = dc.budgetFee ?? Money.zero;
    final originalValue = dc.serviceValue ?? Money.zero;
    widget.onSave(
      problem: _problem,
      budget: _budget,
      observation: _observation,
      warrantyDays: _warrantyDays,
      budgetFee: _budgetFee == originalFee ? null : _budgetFee,
      serviceValue: _serviceValue == originalValue ? null : _serviceValue,
      technicianName: _technicianName,
      entryDate: _entryDate.isSameCalendarDay(originalEntry)
          ? null
          : originalEntry.onCalendarDayOf(_entryDate),
    );
  }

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

  String _moreDetailsSummary(OrderDetailsViewData data) {
    final dc = data.deviceCustomer;
    final entry = dc.entryDate;
    String two(int value) => value.toString().padLeft(2, '0');
    final days = data.warrantyDays;
    final warranty = days != null && days > 0 ? '${days}d' : 'Sem garantia';
    final technician = dc.technicianName?.trim();
    final value = dc.revision ? Money.zero : (dc.serviceValue ?? Money.zero);
    return '${two(entry.day)}/${two(entry.month)} · $warranty · '
        '${technician == null || technician.isEmpty ? 'Sem técnico' : technician.capitalizeAllWords} · '
        '${value.toBrCurrency}';
  }

  Widget _diagnosisBlock({
    required bool editing,
    required OrderDetailsViewData data,
  }) {
    final dc = data.deviceCustomer;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 6,
            children: [
              const Icon(
                Symbols.description,
                size: 17,
                color: WsColors.primary,
              ),
              Expanded(
                child: Text(
                  'Diagnóstico',
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.titleSm.copyWith(
                    color: WsColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          OrderEditableText(
            editing: editing,
            label: 'Problema relatado',
            semanticsIdentifier: 'orderDetails.problem',
            value: dc.problem,
            hintText: 'Descreva o problema relatado pelo cliente...',
            maxLines: 3,
            validator: FormValidators.problem,
            onSave: (v) => _problem = v,
          ),
          OrderEditableText(
            editing: editing,
            label: 'Diagnóstico / Orçamento técnico',
            semanticsIdentifier: 'orderDetails.budget',
            value: dc.budget ?? '',
            emptyText: 'Ainda sem diagnóstico',
            hintText: 'Descreva o diagnóstico e orçamento para o conserto...',
            maxLines: 3,
            onSave: (v) => _budget = v,
          ),
        ],
      ),
    );
  }

  Widget _moreDetailsCard({
    required OrderDetailsViewData data,
    required bool editing,
    required bool expanded,
    required bool isClosed,
    required bool warrantyLocked,
    required bool isRevision,
    required Money budgetFee,
    required Money serviceValue,
  }) {
    final dc = data.deviceCustomer;
    final departure = dc.departureDate;
    return Material(
      color: WsColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WsRadius.md),
        side: const BorderSide(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            identifier: 'orderDetails.moreDetails.toggle',
            button: true,
            expanded: expanded,
            child: InkWell(
              mouseCursor: editing
                  ? MouseCursor.defer
                  : SystemMouseCursors.click,
              onTap: editing
                  ? null
                  : () => setState(
                      () => _moreDetailsExpanded = !_moreDetailsExpanded,
                    ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            'Mais detalhes da OS',
                            style: WsTextStyles.bodySm.copyWith(
                              fontWeight: FontWeight.w600,
                              color: WsColors.textPrimary,
                            ),
                          ),
                          Text(
                            _moreDetailsSummary(data),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: WsTextStyles.labelMd.copyWith(
                              fontFamily: WsFonts.mono,
                              fontWeight: FontWeight.w500,
                              color: WsColors.textMuted,
                            ),
                          ),
                        ],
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
          ),
          if (expanded) ...[
            const Divider(height: 1, thickness: 1, color: WsColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  OrderWarrantyAndAccessoriesSection(
                    data: data,
                    canEditAccessories: !isClosed,
                    onEditAccessories: widget.onEditAccessories,
                  ),
                  OrderSectionCard(
                    icon: Symbols.calendar_today,
                    title: 'Datas e Condições',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        OrderEditableDate(
                          editing: editing,
                          label: 'Data de entrada',
                          semanticsIdentifier: 'orderDetails.entryDate',
                          value: dc.entryDate,
                          onSelected: (date) => _entryDate = date,
                        ),
                        if (departure != null)
                          isClosed
                              ? OrderClickableDepartureDate(
                                  date: departure,
                                  onTap: _pickDepartureDate,
                                )
                              : OrderReadValue(
                                  label: 'Data de saída',
                                  value: departure.formatDate(),
                                  locked: editing,
                                  mono: true,
                                ),
                        OrderEditableText(
                          editing: editing && !warrantyLocked,
                          locked: warrantyLocked,
                          label: 'Garantia (dias)',
                          semanticsIdentifier: 'orderDetails.warrantyDays',
                          value: data.warrantyDays?.toString() ?? '',
                          displayValue: data.warrantyDays == null
                              ? null
                              : '${data.warrantyDays} dias',
                          emptyText: 'Sem garantia',
                          hintText: 'Dias (vazio = sem garantia)',
                          keyboardType: TextInputType.number,
                          mono: true,
                          validator: (value) {
                            final trimmed = (value ?? '').trim();
                            if (trimmed.isEmpty) return null;
                            final parsed = int.tryParse(trimmed);
                            if (parsed == null || parsed < 0) {
                              return 'Informe um número válido';
                            }
                            return null;
                          },
                          onSave: (v) => _warrantyDays = v.isEmpty
                              ? null
                              : int.tryParse(v),
                        ),
                      ],
                    ),
                  ),
                  OrderSectionCard(
                    icon: Symbols.payments,
                    title: 'Valores',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 4,
                          children: [
                            OrderEditableMoney(
                              editing: editing && !isRevision,
                              locked: isRevision,
                              lockTooltip: isRevision
                                  ? 'Revisão é sem cobrança. Desmarque a revisão para cobrar.'
                                  : null,
                              label: 'Taxa de orçamento',
                              semanticsIdentifier: 'orderDetails.budgetFee',
                              value: budgetFee,
                              onSave: (v) => _budgetFee = v,
                            ),
                            if (!isRevision && budgetFee.isPositive)
                              OrderBudgetFeePill(
                                collected: dc.computedBudgetFeeCollected,
                              ),
                          ],
                        ),
                        OrderEditableMoney(
                          editing: editing && !isRevision,
                          locked: isRevision,
                          lockTooltip: isRevision
                              ? 'Revisão é sem cobrança. Desmarque a revisão para cobrar.'
                              : null,
                          label: 'Valor do serviço',
                          semanticsIdentifier: 'orderDetails.serviceValue',
                          value: serviceValue,
                          emphasize: true,
                          onSave: (v) => _serviceValue = v,
                        ),
                        if (isRevision) const OrderRevisionNoChargeNotice(),
                      ],
                    ),
                  ),
                  OrderSectionCard(
                    icon: Symbols.engineering,
                    title: 'Responsável e notas',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 12,
                      children: [
                        OrderEditableTechnician(
                          editing: editing,
                          value: dc.technicianName,
                          onSave: (v) => _technicianName = v,
                        ),
                        OrderEditableText(
                          editing: editing,
                          label: 'Observações',
                          semanticsIdentifier: 'orderDetails.observation',
                          value: dc.observation,
                          emptyText: 'Sem observações',
                          hintText: 'Descreva a observação...',
                          maxLines: 3,
                          onSave: (v) => _observation = v,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final dc = data.deviceCustomer;
    final isClosed = dc.isClosed;
    final editing = widget.isEditing && !isClosed;
    final moreExpanded = _moreDetailsExpanded || editing;
    final isRevision = dc.revision;
    final warrantyLocked = const [
      StatusEnum.delivered,
      StatusEnum.notApproved,
      StatusEnum.disposed,
    ].contains(dc.deviceStatus);
    final budgetFee = isRevision ? Money.zero : (dc.budgetFee ?? Money.zero);
    final serviceValue = isRevision
        ? Money.zero
        : (dc.serviceValue ?? Money.zero);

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
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    if (widget.closedBanner != null) widget.closedBanner!,
                    if (editing) const OrderEditingBanner(),
                    WsCard(
                      key: widget.mainCardKey,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 16,
                        children: [
                          widget.summaryHeader,
                          _diagnosisBlock(editing: editing, data: data),
                        ],
                      ),
                    ),
                    _moreDetailsCard(
                      data: data,
                      editing: editing,
                      expanded: moreExpanded,
                      isClosed: isClosed,
                      warrantyLocked: warrantyLocked,
                      isRevision: isRevision,
                      budgetFee: budgetFee,
                      serviceValue: serviceValue,
                    ),
                    widget.paymentsCard,
                    widget.photosCard,
                    widget.tabsSection,
                  ],
                ),
              ),
            ),
          ),
        ),
        if (!isClosed)
          _MobileFooter(
            isEditing: widget.isEditing,
            onEdit: widget.onStartEditing,
            onCancel: _handleCancel,
            onSave: _handleSave,
          ),
      ],
    );
  }
}

/// Rodapé fixo do mobile: "Editar OS" fora da edição; "Cancelar" +
/// "Salvar alterações" em edição. Mantém os identificadores da barra do
/// desktop (`orderDetails.edit` / `cancelEdit` / `save`).
class _MobileFooter extends StatelessWidget {
  final bool isEditing;
  final VoidCallback onEdit;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _MobileFooter({
    required this.isEditing,
    required this.onEdit,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final buttonTextStyle = WsTextStyles.bodyMd.copyWith(
      fontWeight: FontWeight.w500,
    );
    return Container(
      decoration: const BoxDecoration(
        color: WsColors.surface,
        border: Border(top: BorderSide(color: WsColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: isEditing
            ? Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: Semantics(
                      identifier: 'orderDetails.cancelEdit',
                      child: OutlinedButton(
                        onPressed: onCancel,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: WsColors.textPrimary,
                          backgroundColor: WsColors.surface,
                          side: const BorderSide(color: WsColors.borderStrong),
                          minimumSize: const Size.fromHeight(44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          textStyle: buttonTextStyle,
                        ),
                        child: const Text(
                          'Cancelar',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Semantics(
                      identifier: 'orderDetails.save',
                      child: FilledButton(
                        onPressed: onSave,
                        style: FilledButton.styleFrom(
                          backgroundColor: WsColors.primary,
                          foregroundColor: WsColors.onPrimary,
                          minimumSize: const Size.fromHeight(44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          textStyle: buttonTextStyle,
                        ),
                        child: const Text(
                          'Salvar alterações',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Semantics(
                identifier: 'orderDetails.edit',
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onEdit,
                    style: FilledButton.styleFrom(
                      backgroundColor: WsColors.primary,
                      foregroundColor: WsColors.onPrimary,
                      minimumSize: const Size.fromHeight(44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      textStyle: buttonTextStyle,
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
