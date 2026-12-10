import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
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

const _pendingText = Color(0xFFB45309);
const _pendingBg = Color(0xFFFEF3C7);
const _pendingBorder = Color(0xFFFCD34D);

/// Blocos operacionais da OS (datas, diagnóstico, valores, observações e técnico).
/// Fora do modo de edição os dados aparecem como texto; em edição viram campos.
/// Quando a OS está encerrada, nada é editável e os botões somem.
class OrderOperationalSections extends StatefulWidget {
  final OrderDetailsViewData data;
  final bool isEditing;
  final VoidCallback onStartEditing;
  final VoidCallback onCancelEditing;
  final ValueChanged<DateTime> onUpdateDepartureDate;
  final void Function({
    required String problem,
    required String budget,
    required String observation,
    required int? warrantyDays,
    required Money? budgetFee,
    required Money? serviceValue,
    required String? technicianName,
    required DateTime? entryDate,
  })
  onSave;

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
      entryDate: _EditableDate(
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
          ? _ClickableDepartureDate(
              date: dc.departureDate!,
              onTap: _pickDepartureDate,
            )
          : _ReadValue(
              label: 'Data de saída',
              value: dc.departureDate!.formatDate(),
              locked: editing,
            ),
      warranty: _EditableText(
        editing: editing && !warrantyLocked,
        locked: editing && warrantyLocked,
        label: 'Garantia (dias)',
        semanticsIdentifier: 'orderDetails.warrantyDays',
        value: data.warrantyDays?.toString() ?? '',
        displayValue: data.warrantyDays == null
            ? null
            : '${data.warrantyDays} dias',
        emptyText: 'Sem garantia',
        hintText: 'Dias (vazio = sem garantia)',
        keyboardType: TextInputType.number,
        validator: (value) {
          final trimmed = (value ?? '').trim();
          if (trimmed.isEmpty) return null;
          final parsed = int.tryParse(trimmed);
          if (parsed == null || parsed < 0) return 'Informe um número válido';
          return null;
        },
        onSave: (v) => _warrantyDays = v.isEmpty ? null : int.tryParse(v),
      ),
      problem: _EditableText(
        editing: editing,
        label: 'Problema relatado',
        semanticsIdentifier: 'orderDetails.problem',
        value: dc.problem,
        hintText: 'Descreva o problema relatado pelo cliente...',
        maxLines: 3,
        validator: FormValidators.problem,
        onSave: (v) => _problem = v,
      ),
      budget: _EditableText(
        editing: editing,
        label: 'Diagnóstico / Orçamento técnico',
        semanticsIdentifier: 'orderDetails.budget',
        value: dc.budget ?? '',
        emptyText: 'Ainda sem diagnóstico',
        hintText: 'Descreva o diagnóstico e orçamento para o conserto...',
        maxLines: 3,
        onSave: (v) => _budget = v,
      ),
      observation: _EditableText(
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
      budgetFee: _EditableMoney(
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
      serviceValue: _EditableMoney(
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
      technician: _EditableTechnician(
        editing: editing,
        value: dc.technicianName,
        onSave: (v) => _technicianName = v,
      ),
      feeStatus: isRevision
          ? const _RevisionNoChargeNotice()
          : _BudgetFeePill(
              hasBudgetFee: budgetFee.isPositive,
              collected: dc.computedBudgetFeeCollected,
            ),
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (editing) const _EditingBanner(),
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
  final Widget feeStatus;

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
  });
}

// ---------------------------------------------------------------------------
// Layout (D-10): Diagnóstico em destaque na largura toda e três cartões
// suaves embaixo (Condições, Valores, Responsável e notas).
// ---------------------------------------------------------------------------

class _CardsLayout extends StatelessWidget {
  final _Fields fields;

  const _CardsLayout({required this.fields});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 720;
        final diagnosis = _SoftCard(
          icon: Icons.description_outlined,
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
        // A17 (D-7): sem "Acessórios deixados"; "Garantia (dias)" junto de "Data de saída".
        final conditions = _SoftCard(
          icon: Icons.event_note_outlined,
          title: 'Datas e Condições',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              fields.entryDate,
              // Empilhadas: lado a lado, a data de saída clicável ficava
              // cortada na largura de 1/3 da tela.
              ?fields.departureDate,
              fields.warranty,
            ],
          ),
        );
        final values = _SoftCard(
          icon: Icons.payments_outlined,
          title: 'Valores',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [fields.budgetFee, fields.serviceValue, fields.feeStatus],
          ),
        );
        final people = _SoftCard(
          icon: Icons.engineering_outlined,
          title: 'Responsável e notas',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [fields.technician, fields.observation],
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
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
                  spacing: 14,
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

class _EditingBanner extends StatelessWidget {
  const _EditingBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: WsColors.primaryBorder),
      ),
      child: Row(
        spacing: 8,
        children: [
          const Icon(Icons.edit_outlined, size: 16, color: WsColors.primary),
          Expanded(
            child: Text(
              'Editando a OS: altere os campos e clique em Salvar alterações.',
              style: WsTextStyles.bodySmall.copyWith(color: WsColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        const Divider(color: WsColors.border, height: 1),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: 12,
          children: [
            if (isEditing)
              Semantics(
                identifier: 'orderDetails.cancelEdit',
                child: OutlinedButton.icon(
                  onPressed: onCancel,
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Cancelar'),
                ),
              ),
            Semantics(
              identifier: isEditing ? 'orderDetails.save' : 'orderDetails.edit',
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: WsColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                ),
                onPressed: isEditing ? onSave : onEdit,
                icon: Icon(
                  isEditing ? Icons.save_outlined : Icons.edit,
                  size: 18,
                ),
                label: Text(isEditing ? 'Salvar alterações' : 'Editar OS'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _IconSquare extends StatelessWidget {
  final IconData icon;

  const _IconSquare({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(WsRadius.sm),
      ),
      child: Icon(icon, size: 18, color: WsColors.primary),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        _IconSquare(icon: icon),
        Expanded(
          child: Text(
            title,
            overflow: TextOverflow.ellipsis,
            style: WsTextStyles.cardTitle.copyWith(color: WsColors.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _SoftCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const _SoftCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          _SectionHeader(icon: icon, title: title),
          child,
        ],
      ),
    );
  }
}

/// Valor em modo leitura: rótulo pequeno em cima e o texto embaixo.
class _ReadValue extends StatelessWidget {
  final String label;
  final String value;
  final String emptyText;
  final bool locked;
  final String? lockTooltip;
  final bool emphasize;

  const _ReadValue({
    required this.label,
    required this.value,
    this.emptyText = 'Não informado',
    this.locked = false,
    this.lockTooltip,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    final isEmpty = value.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Row(
          spacing: 4,
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: WsTextStyles.fieldLabel.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ),
            if (locked)
              Tooltip(
                message: lockTooltip ?? 'Não editável neste status',
                child: const Icon(
                  Icons.lock_outline,
                  size: 12,
                  color: WsColors.textMuted,
                ),
              ),
          ],
        ),
        Text(
          isEmpty ? emptyText : value,
          style: (emphasize ? WsTextStyles.cardTitle : WsTextStyles.bodySmall)
              .copyWith(
                fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400,
                fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
                color: isEmpty ? WsColors.textMuted : WsColors.textPrimary,
              ),
        ),
      ],
    );
  }
}

/// A11 (D-3): Data de saída clicável em OS encerrada — abre o seletor direto.
class _ClickableDepartureDate extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const _ClickableDepartureDate({required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          'Data de saída',
          overflow: TextOverflow.ellipsis,
          style: WsTextStyles.fieldLabel.copyWith(
            color: WsColors.textSecondary,
          ),
        ),
        Tooltip(
          message: 'Clique para corrigir a data de saída',
          child: Semantics(
            identifier: 'orderDetails.departureDate',
            button: true,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(WsRadius.sm),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: WsColors.surface,
                  borderRadius: BorderRadius.circular(WsRadius.sm),
                  border: Border.all(color: WsColors.primaryBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Flexible(
                      child: Text(
                        date.formatDate(),
                        overflow: TextOverflow.ellipsis,
                        style: WsTextStyles.fieldLabel.copyWith(
                          color: WsColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.edit_calendar_outlined,
                      size: 15,
                      color: WsColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EditableText extends StatelessWidget {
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
  final String? Function(String?)? validator;
  final ValueChanged<String> onSave;

  const _EditableText({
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
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    if (!editing) {
      return _ReadValue(
        label: label,
        value: displayValue ?? value,
        emptyText: emptyText,
        locked: locked,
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

class _EditableMoney extends StatelessWidget {
  final bool editing;
  final bool locked;
  final String? lockTooltip;
  final String label;
  final String semanticsIdentifier;
  final Money value;
  final bool emphasize;
  final ValueChanged<Money> onSave;

  const _EditableMoney({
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
      return _ReadValue(
        label: label,
        value: value.toBrCurrency,
        locked: locked,
        lockTooltip: lockTooltip,
        emphasize: emphasize,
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

class _EditableDate extends StatelessWidget {
  final bool editing;
  final String label;
  final String semanticsIdentifier;
  final DateTime value;
  final ValueChanged<DateTime> onSelected;

  const _EditableDate({
    required this.editing,
    required this.label,
    required this.semanticsIdentifier,
    required this.value,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (!editing) return _ReadValue(label: label, value: value.formatDate());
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

class _EditableTechnician extends StatelessWidget {
  final bool editing;
  final String? value;
  final ValueChanged<String?> onSave;

  const _EditableTechnician({
    required this.editing,
    required this.value,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    if (!editing) {
      return _ReadValue(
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

class _RevisionNoChargeNotice extends StatelessWidget {
  const _RevisionNoChargeNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: WsColors.primaryBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          const Icon(Icons.info_outline, size: 15, color: WsColors.primary),
          Expanded(
            child: Text(
              'Revisão é sem cobrança. Desmarque a revisão para cobrar.',
              style: WsTextStyles.badge.copyWith(
                color: WsColors.primaryDark,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetFeePill extends StatelessWidget {
  final bool hasBudgetFee;
  final bool collected;

  const _BudgetFeePill({required this.hasBudgetFee, required this.collected});

  @override
  Widget build(BuildContext context) {
    final (
      IconData icon,
      String label,
      Color bg,
      Color border,
      Color fg,
    ) = switch ((hasBudgetFee, collected)) {
      (false, _) => (
        Icons.remove_circle_outline,
        'Sem taxa de orçamento',
        WsColors.surfaceSubtle,
        WsColors.border,
        WsColors.textSecondary,
      ),
      (true, true) => (
        Icons.check_circle_outline,
        'Taxa coletada',
        WsColors.warrantyBg,
        WsColors.warrantyBorder,
        WsColors.warrantyText,
      ),
      (true, false) => (
        Icons.schedule,
        'Taxa pendente',
        _pendingBg,
        _pendingBorder,
        _pendingText,
      ),
    };

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(WsRadius.pill),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(icon, size: 14, color: fg),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: WsTextStyles.badge.copyWith(color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
