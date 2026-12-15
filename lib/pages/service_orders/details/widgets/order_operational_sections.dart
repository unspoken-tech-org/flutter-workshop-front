import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/currency_input_formatter.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_date_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_dropdown_button_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

/// Valores do formulário operacional da OS enviados ao salvar.
typedef OrderSaveCallback =
    void Function({
      required String problem,
      required String budget,
      required String observation,
      required int? warrantyDays,
      required Money? budgetFee,
      required Money? serviceValue,
      required String? technicianName,
      required DateTime? entryDate,
    });

/// Aviso exibido no topo do card principal enquanto a OS está em edição.
class OrderEditingBanner extends StatelessWidget {
  const OrderEditingBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: WsColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        spacing: 8,
        children: [
          const Icon(Symbols.edit_note, size: 16, color: WsColors.primary),
          Expanded(
            child: Text(
              'Editando a OS: altere os campos e clique em Salvar alterações.',
              style: WsTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w500,
                color: WsColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Blocos operacionais da OS (datas, diagnóstico, valores, observações e técnico).
/// Fora do modo de edição os dados aparecem como texto; em edição viram campos.
/// Quando a OS está encerrada, nada é editável e os botões somem.
class OrderOperationalSections extends StatefulWidget {
  final OrderDetailsViewData data;
  final bool isEditing;
  final VoidCallback onStartEditing;
  final VoidCallback onCancelEditing;
  final ValueChanged<DateTime> onUpdateDepartureDate;
  final OrderSaveCallback onSave;

  const OrderOperationalSections({
    super.key,
    required this.data,
    required this.isEditing,
    required this.onStartEditing,
    required this.onCancelEditing,
    required this.onUpdateDepartureDate,
    required this.onSave,
  });

  @override
  State<OrderOperationalSections> createState() =>
      _OrderOperationalSectionsState();
}

class _OrderOperationalSectionsState extends State<OrderOperationalSections> {
  final _formKey = GlobalKey<FormState>();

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
  void didUpdateWidget(covariant OrderOperationalSections oldWidget) {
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

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final dc = data.deviceCustomer;
    final isClosed = dc.isClosed;
    final isRevision = dc.revision;
    final editing = widget.isEditing && !isClosed;
    final warrantyLocked = const [
      StatusEnum.delivered,
      StatusEnum.notApproved,
      StatusEnum.disposed,
    ].contains(dc.deviceStatus);
    final budgetFee = isRevision ? Money.zero : (dc.budgetFee ?? Money.zero);
    final serviceValue = isRevision
        ? Money.zero
        : (dc.serviceValue ?? Money.zero);

    final fields = _Fields(
      editing: editing,
      entryDate: OrderEditableDate(
        editing: editing,
        label: 'Data de entrada',
        semanticsIdentifier: 'orderDetails.entryDate',
        value: dc.entryDate,
        onSelected: (date) => _entryDate = date,
      ),
      // A11 (D-3): em OS encerrada, clicável fora da edição e abre o seletor direto.
      departureDate: dc.departureDate == null
          ? null
          : isClosed
          ? OrderClickableDepartureDate(
              date: dc.departureDate!,
              onTap: _pickDepartureDate,
            )
          : OrderReadValue(
              label: 'Data de saída',
              value: dc.departureDate!.formatDate(),
              locked: editing,
              mono: true,
            ),
      warranty: OrderEditableText(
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
          if (parsed == null || parsed < 0) return 'Informe um número válido';
          return null;
        },
        onSave: (v) => _warrantyDays = v.isEmpty ? null : int.tryParse(v),
      ),
      problem: OrderEditableText(
        editing: editing,
        label: 'Problema relatado',
        semanticsIdentifier: 'orderDetails.problem',
        value: dc.problem,
        hintText: 'Descreva o problema relatado pelo cliente...',
        maxLines: 3,
        uppercaseLabel: true,
        validator: FormValidators.problem,
        onSave: (v) => _problem = v,
      ),
      budget: OrderEditableText(
        editing: editing,
        label: 'Diagnóstico / Orçamento técnico',
        semanticsIdentifier: 'orderDetails.budget',
        value: dc.budget ?? '',
        emptyText: 'Ainda sem diagnóstico',
        hintText: 'Descreva o diagnóstico e orçamento para o conserto...',
        maxLines: 3,
        uppercaseLabel: true,
        onSave: (v) => _budget = v,
      ),
      observation: OrderEditableText(
        editing: editing,
        label: 'Observações',
        semanticsIdentifier: 'orderDetails.observation',
        value: dc.observation,
        emptyText: 'Sem observações',
        hintText: 'Descreva a observação...',
        maxLines: 3,
        onSave: (v) => _observation = v,
      ),
      // A6 / Decisão 13: em revisão, taxa e valor ficam zerados e bloqueados.
      budgetFee: OrderEditableMoney(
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
      serviceValue: OrderEditableMoney(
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
      technician: OrderEditableTechnician(
        editing: editing,
        value: dc.technicianName,
        onSave: (v) => _technicianName = v,
      ),
      feeStatus: !isRevision && budgetFee.isPositive
          ? OrderBudgetFeePill(collected: dc.computedBudgetFeeCollected)
          : null,
      revisionNotice: isRevision ? const OrderRevisionNoChargeNotice() : null,
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          _CardsLayout(fields: fields),
          if (!isClosed)
            _ActionBar(
              isEditing: widget.isEditing,
              onEdit: widget.onStartEditing,
              onSave: _handleSave,
              onCancel: () {
                _formKey.currentState?.reset();
                widget.onCancelEditing();
              },
            ),
        ],
      ),
    );
  }
}

/// Widgets já montados de cada campo; cada variante só decide onde ficam.
class _Fields {
  final bool editing;
  final Widget entryDate;
  final Widget? departureDate;
  final Widget warranty;
  final Widget problem;
  final Widget budget;
  final Widget observation;
  final Widget budgetFee;
  final Widget serviceValue;
  final Widget technician;
  final Widget? feeStatus;
  final Widget? revisionNotice;

  const _Fields({
    required this.editing,
    required this.entryDate,
    required this.departureDate,
    required this.warranty,
    required this.problem,
    required this.budget,
    required this.observation,
    required this.budgetFee,
    required this.serviceValue,
    required this.technician,
    required this.feeStatus,
    required this.revisionNotice,
  });
}

// ---------------------------------------------------------------------------
// Layout: Diagnóstico na largura toda e três cartões embaixo
// (Datas e Condições, Valores, Responsável e notas).
// ---------------------------------------------------------------------------

class _CardsLayout extends StatelessWidget {
  final _Fields fields;

  const _CardsLayout({required this.fields});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 600;
        final diagnosis = OrderSectionCard(
          icon: Symbols.description,
          title: 'Diagnóstico',
          child: narrow
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [fields.problem, fields.budget],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 20,
                  children: [
                    Expanded(child: fields.problem),
                    Expanded(child: fields.budget),
                  ],
                ),
        );
        final conditions = OrderSectionCard(
          icon: Symbols.calendar_today,
          title: 'Datas e Condições',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              fields.entryDate,
              ?fields.departureDate,
              fields.warranty,
            ],
          ),
        );
        final values = OrderSectionCard(
          icon: Symbols.payments,
          title: 'Valores',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [fields.budgetFee, ?fields.feeStatus],
              ),
              fields.serviceValue,
              ?fields.revisionNotice,
            ],
          ),
        );
        final people = OrderSectionCard(
          icon: Symbols.engineering,
          title: 'Responsável e notas',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [fields.technician, fields.observation],
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            diagnosis,
            if (narrow) ...[
              conditions,
              values,
              people,
            ] else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    Expanded(child: conditions),
                    Expanded(child: values),
                    Expanded(child: people),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Blocos compartilhados.
// ---------------------------------------------------------------------------

class _ActionBar extends StatelessWidget {
  final bool isEditing;
  final VoidCallback onEdit;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  const _ActionBar({
    required this.isEditing,
    required this.onEdit,
    required this.onSave,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final buttonTextStyle = WsTextStyles.bodyMd.copyWith(
      fontWeight: FontWeight.w500,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const Divider(color: WsColors.border, height: 1),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 10,
          runSpacing: 8,
          children: [
            if (isEditing)
              Semantics(
                identifier: 'orderDetails.cancelEdit',
                child: OutlinedButton.icon(
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: WsColors.textPrimary,
                    backgroundColor: WsColors.surface,
                    side: const BorderSide(color: WsColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    textStyle: buttonTextStyle,
                  ),
                  icon: const Icon(Symbols.close, size: 16),
                  label: const Text('Cancelar'),
                ),
              ),
            Semantics(
              identifier: isEditing ? 'orderDetails.save' : 'orderDetails.edit',
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: WsColors.primary,
                  foregroundColor: WsColors.onPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  textStyle: buttonTextStyle,
                ),
                onPressed: isEditing ? onSave : onEdit,
                icon: Icon(isEditing ? Symbols.save : Symbols.edit, size: 16),
                label: Text(isEditing ? 'Salvar alterações' : 'Editar OS'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class OrderSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const OrderSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(icon, size: 20, color: WsColors.primary),
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.titleSm.copyWith(
                    color: WsColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          child,
        ],
      ),
    );
  }
}

/// Valor em modo leitura: rótulo pequeno em cima e o texto embaixo.
class OrderReadValue extends StatelessWidget {
  final String label;
  final String value;
  final String emptyText;
  final bool locked;
  final String? lockTooltip;
  final bool emphasize;
  final bool mono;
  final bool uppercaseLabel;

  const OrderReadValue({
    super.key,
    required this.label,
    required this.value,
    this.emptyText = 'Não informado',
    this.locked = false,
    this.lockTooltip,
    this.emphasize = false,
    this.mono = false,
    this.uppercaseLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    final isEmpty = value.trim().isEmpty;
    final labelStyle = uppercaseLabel
        ? WsTextStyles.labelMd.copyWith(
            color: WsColors.textMuted,
            letterSpacing: 0.6,
          )
        : WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary);
    final TextStyle valueStyle;
    if (isEmpty) {
      valueStyle = WsTextStyles.bodySm.copyWith(
        fontStyle: FontStyle.italic,
        color: WsColors.textMuted,
      );
    } else if (emphasize) {
      valueStyle = WsTextStyles.titleSm.copyWith(
        fontFamily: mono ? WsFonts.mono : null,
        fontWeight: FontWeight.w600,
        color: WsColors.textPrimary,
      );
    } else if (mono) {
      valueStyle = WsTextStyles.bodySm.copyWith(
        fontFamily: WsFonts.mono,
        fontWeight: FontWeight.w600,
        color: WsColors.textPrimary,
      );
    } else {
      valueStyle = WsTextStyles.bodySm.copyWith(
        fontWeight: FontWeight.w500,
        color: WsColors.textPrimary,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Row(
          spacing: 4,
          children: [
            Flexible(
              child: Text(
                uppercaseLabel ? label.toUpperCase() : label,
                overflow: TextOverflow.ellipsis,
                style: labelStyle,
              ),
            ),
            if (locked)
              Tooltip(
                message: lockTooltip ?? 'Não editável neste status',
                child: const Icon(
                  Symbols.lock,
                  size: 12,
                  color: WsColors.textMuted,
                ),
              ),
          ],
        ),
        Text(isEmpty ? emptyText : value, style: valueStyle),
      ],
    );
  }
}

/// A11 (D-3): Data de saída clicável em OS encerrada — abre o seletor direto.
class OrderClickableDepartureDate extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const OrderClickableDepartureDate({
    super.key,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          'Data de saída',
          overflow: TextOverflow.ellipsis,
          style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
        ),
        Tooltip(
          message: 'Clique para corrigir a data de saída',
          child: Semantics(
            identifier: 'orderDetails.departureDate',
            button: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                mouseCursor: SystemMouseCursors.click,
                onTap: onTap,
                borderRadius: BorderRadius.circular(WsRadius.xs),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Flexible(
                        child: Text(
                          date.formatDate(),
                          overflow: TextOverflow.ellipsis,
                          style: WsTextStyles.bodySm.copyWith(
                            fontFamily: WsFonts.mono,
                            fontWeight: FontWeight.w600,
                            color: WsColors.textPrimary,
                          ),
                        ),
                      ),
                      const Icon(
                        Symbols.edit,
                        size: 14,
                        color: WsColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class OrderEditableText extends StatelessWidget {
  final bool editing;
  final bool locked;
  final String label;
  final String semanticsIdentifier;
  final String value;
  final String? displayValue;
  final String emptyText;
  final String? hintText;
  final int maxLines;
  final TextInputType? keyboardType;
  final bool mono;
  final bool uppercaseLabel;
  final String? Function(String?)? validator;
  final ValueChanged<String> onSave;

  const OrderEditableText({
    super.key,
    required this.editing,
    required this.label,
    required this.semanticsIdentifier,
    required this.value,
    required this.onSave,
    this.locked = false,
    this.displayValue,
    this.emptyText = 'Não informado',
    this.hintText,
    this.maxLines = 1,
    this.keyboardType,
    this.mono = false,
    this.uppercaseLabel = false,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    if (!editing) {
      return OrderReadValue(
        label: label,
        value: displayValue ?? value,
        emptyText: emptyText,
        locked: locked,
        mono: mono,
        uppercaseLabel: uppercaseLabel,
      );
    }
    return CustomTextField(
      semanticsIdentifier: semanticsIdentifier,
      headerLabel: label,
      value: value,
      hintText: hintText,
      maxLines: maxLines,
      errorMaxLines: 2,
      keyboardType: keyboardType,
      validator: validator,
      onSave: (v) => onSave((v ?? '').trim()),
    );
  }
}

class OrderEditableMoney extends StatelessWidget {
  final bool editing;
  final bool locked;
  final String? lockTooltip;
  final String label;
  final String semanticsIdentifier;
  final Money value;
  final bool emphasize;
  final ValueChanged<Money> onSave;

  const OrderEditableMoney({
    super.key,
    required this.editing,
    required this.label,
    required this.semanticsIdentifier,
    required this.value,
    required this.onSave,
    this.locked = false,
    this.lockTooltip,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!editing) {
      return OrderReadValue(
        label: label,
        value: value.toBrCurrency,
        locked: locked,
        lockTooltip: lockTooltip,
        emphasize: emphasize,
        mono: true,
      );
    }
    return CustomTextField(
      semanticsIdentifier: semanticsIdentifier,
      headerLabel: label,
      maxLines: 1,
      errorMaxLines: 2,
      value: value.toBrCurrency,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: <TextInputFormatter>[CurrencyInputFormatter()],
      validator: FormValidators.optionalMoney,
      onSave: (v) => onSave(Money.tryParseBr(v) ?? Money.zero),
    );
  }
}

class OrderEditableDate extends StatelessWidget {
  final bool editing;
  final String label;
  final String semanticsIdentifier;
  final DateTime value;
  final ValueChanged<DateTime> onSelected;

  const OrderEditableDate({
    super.key,
    required this.editing,
    required this.label,
    required this.semanticsIdentifier,
    required this.value,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (!editing) {
      return OrderReadValue(
        label: label,
        value: value.formatDate(),
        mono: true,
      );
    }
    return CustomDateFormField(
      errorMaxLines: 2,
      headerLabel: label,
      semanticsIdentifier: semanticsIdentifier,
      value: value.formatDate(),
      validator: FormValidators.required('Data de entrada é obrigatória'),
      onSelected: (date, _) => onSelected(date),
      onSave: (text) {
        final parsed = BrFormat.tryParseDate(text);
        if (parsed != null) onSelected(parsed);
      },
    );
  }
}

class OrderEditableTechnician extends StatelessWidget {
  final bool editing;
  final String? value;
  final ValueChanged<String?> onSave;

  const OrderEditableTechnician({
    super.key,
    required this.editing,
    required this.value,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    if (!editing) {
      return OrderReadValue(
        label: 'Técnico responsável',
        value: value?.capitalizeAllWords ?? '',
        emptyText: 'Sem técnico',
      );
    }
    final technicians = context.read<OrderDetailsCatalog>().technicians;
    final known = technicians.contains(value);
    return CustomDropdownButtonFormField(
      semanticsIdentifier: 'orderDetails.technician',
      headerLabel: 'Técnico responsável',
      initialValue: known ? value : null,
      hintText: value,
      items: technicians,
      validator: FormValidators.required('Selecione um técnico'),
      onSave: onSave,
    );
  }
}

class OrderRevisionNoChargeNotice extends StatelessWidget {
  const OrderRevisionNoChargeNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: WsColors.infoTint,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: WsColors.info.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Symbols.info, size: 14, color: WsColors.info),
          ),
          Expanded(
            child: Text(
              'Revisão é sem cobrança. Desmarque a revisão para cobrar.',
              style: WsTextStyles.labelMd.copyWith(
                fontWeight: FontWeight.w400,
                color: WsColors.info,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OrderBudgetFeePill extends StatelessWidget {
  final bool collected;

  const OrderBudgetFeePill({super.key, required this.collected});

  @override
  Widget build(BuildContext context) {
    final (String label, Color bg, Color fg) = collected
        ? ('Taxa coletada', WsColors.successTint, WsColors.success)
        : ('Taxa pendente', WsColors.warningTint, WsColors.warning);

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(WsRadius.pill),
        ),
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: WsTextStyles.labelMd.copyWith(color: fg),
        ),
      ),
    );
  }
}
