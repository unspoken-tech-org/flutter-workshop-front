import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/currency_input_formatter.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/order_operational_sections.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

/// Visão focada de edição da OS no mobile (< 800px), fiel ao Stitch
/// "Detalhes da OS — Mobile (Modo Edição)": barra superior própria, faixa de
/// contexto, os 4 cards operacionais e rodapé fixo com Cancelar/Salvar.
///
/// Só é montada com a OS aberta (`!isClosed`); o layout desktop e o modo
/// leitura mobile continuam nos widgets existentes.
class MobileOrderEditView extends StatefulWidget {
  final OrderDetailsViewData data;
  final ScrollController scrollController;
  final VoidCallback onCancelEditing;
  final OrderSaveCallback onSave;

  const MobileOrderEditView({
    super.key,
    required this.data,
    required this.scrollController,
    required this.onCancelEditing,
    required this.onSave,
  });

  @override
  State<MobileOrderEditView> createState() => _MobileOrderEditViewState();
}

class _MobileOrderEditViewState extends State<MobileOrderEditView> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _problemController;
  late final TextEditingController _budgetController;
  late final TextEditingController _entryDateController;
  late final TextEditingController _warrantyDaysController;
  late final TextEditingController _budgetFeeController;
  late final TextEditingController _serviceValueController;
  late final TextEditingController _observationController;

  DateTime? _entryDate;
  String? _technicianName;

  @override
  void initState() {
    super.initState();
    final data = widget.data;
    final dc = data.deviceCustomer;
    final isRevision = dc.revision;
    final budgetFee = isRevision ? Money.zero : (dc.budgetFee ?? Money.zero);
    final serviceValue = isRevision
        ? Money.zero
        : (dc.serviceValue ?? Money.zero);

    _problemController = TextEditingController(text: dc.problem);
    _budgetController = TextEditingController(text: dc.budget ?? '');
    _entryDateController = TextEditingController(
      text: dc.entryDate.formatDate(),
    );
    _warrantyDaysController = TextEditingController(
      text: data.warrantyDays?.toString() ?? '',
    );
    _budgetFeeController = TextEditingController(text: budgetFee.toBrCurrency);
    _serviceValueController = TextEditingController(
      text: serviceValue.toBrCurrency,
    );
    _observationController = TextEditingController(text: dc.observation);
    _entryDate = dc.entryDate;
    _technicianName = dc.technicianName;
  }

  @override
  void dispose() {
    _problemController.dispose();
    _budgetController.dispose();
    _entryDateController.dispose();
    _warrantyDaysController.dispose();
    _budgetFeeController.dispose();
    _serviceValueController.dispose();
    _observationController.dispose();
    super.dispose();
  }

  void _handleCancel() {
    _formKey.currentState?.reset();
    widget.onCancelEditing();
  }

  Money _parseMoney(String text) => Money.tryParseBr(text) ?? Money.zero;

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _formKey.currentState?.save();

    final data = widget.data;
    final dc = data.deviceCustomer;
    final originalEntry = dc.entryDate;
    final originalFee = dc.budgetFee ?? Money.zero;
    final originalValue = dc.serviceValue ?? Money.zero;
    final warrantyText = _warrantyDaysController.text.trim();
    final budgetFee = _parseMoney(_budgetFeeController.text);
    final serviceValue = _parseMoney(_serviceValueController.text);

    widget.onSave(
      problem: _problemController.text.trim(),
      budget: _budgetController.text.trim(),
      observation: _observationController.text.trim(),
      warrantyDays: warrantyText.isEmpty ? null : int.tryParse(warrantyText),
      budgetFee: budgetFee == originalFee ? null : budgetFee,
      serviceValue: serviceValue == originalValue ? null : serviceValue,
      technicianName: _technicianName,
      entryDate:
          _entryDate == null || _entryDate!.isSameCalendarDay(originalEntry)
          ? null
          : originalEntry.onCalendarDayOf(_entryDate!),
    );
  }

  Future<void> _pickEntryDate() async {
    final now = DateTime.now();
    final firstDate = DateTime(2000);
    var initialDate = BrFormat.tryParseDate(_entryDateController.text) ?? now;
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(now)) initialDate = now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _entryDate = picked;
      _entryDateController.text = BrFormat.date(picked);
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final dc = data.deviceCustomer;
    final isRevision = dc.revision;
    final warrantyLocked = const [
      StatusEnum.delivered,
      StatusEnum.notApproved,
      StatusEnum.disposed,
    ].contains(dc.deviceStatus);
    final budgetFee = isRevision ? Money.zero : (dc.budgetFee ?? Money.zero);
    final budgetFeeLocked = isRevision || dc.computedBudgetFeeCollected;
    final serviceValueLocked = isRevision;
    final budgetFeeLabelColor = budgetFeeLocked
        ? WsColors.textSecondary
        : WsColors.textPrimary;
    final serviceValueLabelColor = serviceValueLocked
        ? WsColors.textSecondary
        : WsColors.textPrimary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _EditTopBar(data: data, onCancel: _handleCancel),
        Expanded(
          child: KeyboardRevealScrollView(
            controller: widget.scrollController,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  const _ContextBanner(),
                  _EditCard(
                    icon: Symbols.description,
                    title: 'Diagnóstico',
                    children: [
                      _LabeledField(
                        label: 'Problema relatado',
                        required: true,
                        child: _EditTextField(
                          semanticsIdentifier: 'orderDetails.problem',
                          controller: _problemController,
                          maxLines: 3,
                          minLines: 3,
                          validator: FormValidators.problem,
                          textInputAction: TextInputAction.newline,
                        ),
                      ),
                      _LabeledField(
                        label: 'Diagnóstico / Orçamento técnico',
                        child: _EditTextField(
                          semanticsIdentifier: 'orderDetails.budget',
                          controller: _budgetController,
                          maxLines: 3,
                          minLines: 3,
                          textInputAction: TextInputAction.newline,
                        ),
                      ),
                    ],
                  ),
                  _EditCard(
                    icon: Symbols.calendar_today,
                    title: 'Datas e garantia',
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          Expanded(
                            child: _LabeledField(
                              label: 'Data de entrada',
                              child: _EditTextField(
                                semanticsIdentifier: 'orderDetails.entryDate',
                                controller: _entryDateController,
                                readOnly: true,
                                onTap: _pickEntryDate,
                                mono: true,
                                keyboardType: TextInputType.datetime,
                                validator: FormValidators.required(
                                  'Data de entrada é obrigatória',
                                ),
                                suffixIcon: const Icon(
                                  Symbols.calendar_today,
                                  size: 18,
                                  color: WsColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: _LabeledField(
                              label: 'Garantia (dias)',
                              child: _EditTextField(
                                semanticsIdentifier:
                                    'orderDetails.warrantyDays',
                                controller: _warrantyDaysController,
                                locked: warrantyLocked,
                                mono: true,
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  final trimmed = (value ?? '').trim();
                                  if (trimmed.isEmpty) return null;
                                  final parsed = int.tryParse(trimmed);
                                  if (parsed == null || parsed < 0) {
                                    return 'Informe um número válido';
                                  }
                                  return null;
                                },
                                suffixIcon: warrantyLocked
                                    ? const Icon(
                                        Symbols.lock,
                                        size: 16,
                                        color: WsColors.textMuted,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  _EditCard(
                    icon: Symbols.payments,
                    title: 'Valores',
                    children: [
                      if (isRevision) const _RevisionNoChargeNotice(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 6,
                              children: [
                                _FieldLabel(
                                  'Taxa de orçamento',
                                  color: budgetFeeLabelColor,
                                ),
                                _EditTextField(
                                  semanticsIdentifier: 'orderDetails.budgetFee',
                                  controller: _budgetFeeController,
                                  locked: budgetFeeLocked,
                                  mono: true,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  inputFormatters: <TextInputFormatter>[
                                    CurrencyInputFormatter(),
                                  ],
                                  validator: FormValidators.optionalMoney,
                                  suffixIcon: budgetFeeLocked
                                      ? const Icon(
                                          Symbols.lock,
                                          size: 16,
                                          color: WsColors.textMuted,
                                        )
                                      : null,
                                ),
                                if (!isRevision && budgetFee.isPositive)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 0),
                                    child: OrderBudgetFeePill(
                                      collected: dc.computedBudgetFeeCollected,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: _LabeledField(
                              label: 'Valor do serviço',
                              color: serviceValueLabelColor,
                              child: _EditTextField(
                                semanticsIdentifier:
                                    'orderDetails.serviceValue',
                                controller: _serviceValueController,
                                locked: serviceValueLocked,
                                mono: true,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: <TextInputFormatter>[
                                  CurrencyInputFormatter(),
                                ],
                                validator: FormValidators.optionalMoney,
                                suffixIcon: serviceValueLocked
                                    ? const Icon(
                                        Symbols.lock,
                                        size: 16,
                                        color: WsColors.textMuted,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  _EditCard(
                    icon: Symbols.person,
                    title: 'Responsável e notas',
                    children: [
                      _LabeledField(
                        label: 'Técnico responsável',
                        child: _TechnicianField(
                          value: dc.technicianName,
                          onChanged: (value) => _technicianName = value,
                        ),
                      ),
                      _LabeledField(
                        label: 'Observações',
                        child: _EditTextField(
                          semanticsIdentifier: 'orderDetails.observation',
                          controller: _observationController,
                          hintText: 'Anotações internas da bancada...',
                          maxLines: 3,
                          minLines: 3,
                          textInputAction: TextInputAction.newline,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        _EditFooter(onCancel: _handleCancel, onSave: _handleSave),
      ],
    );
  }
}

class _EditTopBar extends StatelessWidget {
  final OrderDetailsViewData data;
  final VoidCallback onCancel;

  const _EditTopBar({required this.data, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    final dc = data.deviceCustomer;
    final titleStyle = WsTextStyles.headlineMd.copyWith(
      color: WsColors.textPrimary,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: WsColors.surface,
        border: Border(bottom: BorderSide(color: WsColors.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            spacing: 8,
            children: [
              Semantics(
                identifier: 'orderDetails.closeEdit',
                button: true,
                child: IconButton(
                  tooltip: 'Cancelar edição',
                  onPressed: onCancel,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  style: IconButton.styleFrom(
                    fixedSize: const Size(44, 44),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: WsColors.textSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(WsRadius.sm),
                    ),
                  ),
                  icon: const Icon(Symbols.close, size: 20),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 1,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: 'Editar ', style: titleStyle),
                          TextSpan(
                            text: orderCodeLabel(dc.deviceId),
                            style: titleStyle.copyWith(
                              fontFamily: WsFonts.mono,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${dc.customerName} · ${dc.typeName} '
                      '${dc.brandName} ${dc.modelName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.bodySm.copyWith(
                        color: WsColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContextBanner extends StatelessWidget {
  const _ContextBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.primary.withValues(alpha: 0.20)),
      ),
      child: Row(
        spacing: 8,
        children: [
          const Icon(Symbols.edit_note, size: 18, color: WsColors.primary),
          Expanded(
            child: Text(
              'Altere os campos desejados e toque em Salvar alterações.',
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

class _EditCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> children;

  const _EditCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return WsCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 8,
            children: [
              Icon(icon, size: 18, color: WsColors.primary),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.titleSm.copyWith(
                    color: WsColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  final bool required;
  final Color? color;

  const _FieldLabel(this.text, {this.required = false, this.color});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: WsColors.danger),
            ),
        ],
      ),
      style: WsTextStyles.bodySm.copyWith(
        fontWeight: FontWeight.w500,
        color: color ?? WsColors.textPrimary,
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final bool required;
  final Color? color;
  final Widget child;

  const _LabeledField({
    required this.label,
    required this.child,
    this.required = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return KeyboardRevealTarget(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          _FieldLabel(label, required: required, color: color),
          child,
        ],
      ),
    );
  }
}

InputDecoration _fieldDecoration({String? hintText, Widget? suffixIcon}) {
  final decoration = WsFieldDecoration.standard(
    hintText: hintText,
    contentPadding: EdgeInsets.fromLTRB(
      12,
      10,
      suffixIcon == null ? 12 : 34,
      10,
    ),
    suffixIcon: suffixIcon == null
        ? null
        : Padding(padding: const EdgeInsets.only(right: 10), child: suffixIcon),
    errorMaxLines: 2,
  );
  return decoration.copyWith(
    constraints: const BoxConstraints(minHeight: 44),
    suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
  );
}

TextStyle _editTextStyle({required bool mono, required bool locked}) {
  final base = mono
      ? WsTextStyles.bodySm.copyWith(
          fontFamily: WsFonts.mono,
          fontFeatures: const [FontFeature.tabularFigures()],
        )
      : WsTextStyles.bodyMd.copyWith();
  return base.copyWith(
    color: locked ? WsColors.textSecondary : WsColors.textPrimary,
  );
}

class _EditTextField extends StatelessWidget {
  final String semanticsIdentifier;
  final TextEditingController controller;
  final bool locked;
  final bool readOnly;
  final bool mono;
  final int? maxLines;
  final int? minLines;
  final String? hintText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final VoidCallback? onTap;
  final Widget? suffixIcon;

  const _EditTextField({
    required this.semanticsIdentifier,
    required this.controller,
    this.locked = false,
    this.readOnly = false,
    this.mono = false,
    this.maxLines = 1,
    this.minLines,
    this.hintText,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.validator,
    this.onTap,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsIdentifier,
      child: TextFormField(
        controller: controller,
        enabled: !locked,
        readOnly: readOnly,
        onTap: locked ? null : onTap,
        maxLines: maxLines,
        minLines: minLines,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        inputFormatters: inputFormatters,
        validator: validator,
        style: _editTextStyle(mono: mono, locked: locked),
        decoration: _fieldDecoration(
          hintText: hintText,
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }
}

class _RevisionNoChargeNotice extends StatelessWidget {
  const _RevisionNoChargeNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: WsColors.warningTint,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: WsColors.warning.withValues(alpha: 0.25)),
      ),
      child: Text(
        'Revisão é sem cobrança. Desmarque a revisão para cobrar.',
        style: WsTextStyles.bodySm.copyWith(
          fontWeight: FontWeight.w500,
          color: WsColors.warning,
          height: 1.3,
        ),
      ),
    );
  }
}

class _TechnicianField extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  const _TechnicianField({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final technicians = context.read<OrderDetailsCatalog>().technicians;
    final known = technicians.contains(value);
    final decoration = _fieldDecoration(hintText: value).copyWith(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    );
    return Semantics(
      identifier: 'orderDetails.technician',
      child: DropdownButtonFormField<String>(
        initialValue: known ? value : null,
        decoration: decoration,
        dropdownColor: WsColors.surface,
        isExpanded: true,
        isDense: true,
        iconSize: 18,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        items: technicians
            .map(
              (item) => DropdownMenuItem(
                value: item,
                child: Semantics(
                  identifier: 'orderDetails.technician.$item',
                  child: Text(
                    item,
                    overflow: TextOverflow.ellipsis,
                    style: WsTextStyles.bodyMd.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
        style: WsTextStyles.bodyMd.copyWith(color: WsColors.textPrimary),
        onChanged: onChanged,
        validator: FormValidators.required('Selecione um técnico'),
      ),
    );
  }
}

class _EditFooter extends StatelessWidget {
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _EditFooter({required this.onCancel, required this.onSave});

  @override
  Widget build(BuildContext context) {
    final cancelTextStyle = WsTextStyles.bodySm.copyWith(
      fontWeight: FontWeight.w500,
    );
    final saveTextStyle = WsTextStyles.bodySm.copyWith(
      fontWeight: FontWeight.w600,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: WsColors.surface,
        border: Border(top: BorderSide(color: WsColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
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
                      side: const BorderSide(color: WsColors.border),
                      minimumSize: const Size.fromHeight(44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                      textStyle: cancelTextStyle,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(WsRadius.sm),
                      ),
                    ),
                    child: const Text('Cancelar', textAlign: TextAlign.center),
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
                        horizontal: 8,
                        vertical: 12,
                      ),
                      textStyle: saveTextStyle,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(WsRadius.sm),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 6,
                      children: [
                        Icon(Symbols.save, size: 18),
                        Flexible(
                          child: Text(
                            'Salvar alterações',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
