import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/currency_input_formatter.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/models/order_details_prototype_models.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_date_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_dropdown_button_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

/// Blocos operacionais da OS (datas, diagnóstico, valores, observações e técnico).
/// Quando a OS está encerrada, todos os campos ficam somente leitura e os
/// botões de edição/salvamento somem.
class OrderOperationalSections extends StatefulWidget {
  final OrderDetailsPrototypeData data;
  final bool isEditing;
  final VoidCallback onStartEditing;
  final VoidCallback onCancelEditing;
  final void Function({
    required String problem,
    required String budget,
    required String observation,
    required String accessories,
    required int? warrantyDays,
    required Money budgetFee,
    required Money serviceValue,
    required String? technicianName,
    required DateTime entryDate,
  })
  onSave;

  const OrderOperationalSections({
    super.key,
    required this.data,
    required this.isEditing,
    required this.onStartEditing,
    required this.onCancelEditing,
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
  late String _accessories;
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
    _accessories = widget.data.accessories;
    _warrantyDays = widget.data.warrantyDays;
    _budgetFee = dc.budgetFee ?? Money.zero;
    _serviceValue = dc.serviceValue ?? Money.zero;
    _technicianName = dc.technicianName;
    _entryDate = dc.entryDate;
  }

  void _handleSave() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _formKey.currentState?.save();
    widget.onSave(
      problem: _problem,
      budget: _budget,
      observation: _observation,
      accessories: _accessories,
      warrantyDays: _warrantyDays,
      budgetFee: _budgetFee,
      serviceValue: _serviceValue,
      technicianName: _technicianName,
      entryDate: _entryDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dc = widget.data.deviceCustomer;
    final isClosed = dc.isClosed;
    final canEdit = widget.isEditing && !isClosed;
    final borderColor = canEdit
        ? WsColors.primaryBorder
        : const Color(0xFFE5E7EB);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 720;
              final leftColumn = Column(
                spacing: 20,
                children: [
                  _SectionCard(
                    icon: Icons.build_outlined,
                    title: 'Datas e Condições da OS',
                    borderColor: borderColor,
                    child: Column(
                      spacing: 16,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 16,
                          children: [
                            Expanded(
                              child: CustomDateFormField(
                                enabled: canEdit,
                                errorMaxLines: 2,
                                headerLabel: 'Data de entrada',
                                semanticsIdentifier:
                                    'proto.orderDetails.entryDate',
                                value: dc.entryDate.formatDate(),
                                validator: FormValidators.required(
                                  'Data de entrada é obrigatória',
                                ),
                                onSelected: (date, _) => _entryDate = date,
                                onSave: (value) {
                                  final parsed = BrFormat.tryParseDate(value);
                                  if (parsed != null) _entryDate = parsed;
                                },
                              ),
                            ),
                            if (dc.departureDate != null)
                              Expanded(
                                // Regra 5: quando departureDate já está preenchida,
                                // é sempre somente leitura (sem picker e sem botão X).
                                child: CustomDateFormField(
                                  enabled: false,
                                  headerLabel: 'Data de saída',
                                  semanticsIdentifier:
                                      'proto.orderDetails.departureDate',
                                  value: dc.departureDate!.formatDate(),
                                ),
                              ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 16,
                          children: [
                            Expanded(
                              flex: 2,
                              child: CustomTextField(
                                semanticsIdentifier:
                                    'proto.orderDetails.accessories',
                                headerLabel: 'Acessórios deixados',
                                value: widget.data.accessories,
                                readOnly: !canEdit,
                                hintText: 'Ex.: Prato de vidro, controle...',
                                onSave: (v) => _accessories = (v ?? '').trim(),
                              ),
                            ),
                            Expanded(
                              child: CustomTextField(
                                semanticsIdentifier:
                                    'proto.orderDetails.warrantyDays',
                                headerLabel: 'Garantia (dias)',
                                value:
                                    widget.data.warrantyDays?.toString() ?? '',
                                hintText: 'Sem garantia',
                                readOnly:
                                    !canEdit ||
                                    const [
                                      StatusEnum.delivered,
                                      StatusEnum.notApproved,
                                      StatusEnum.disposed,
                                    ].contains(dc.deviceStatus),
                                enabled: !const [
                                  StatusEnum.delivered,
                                  StatusEnum.notApproved,
                                  StatusEnum.disposed,
                                ].contains(dc.deviceStatus),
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
                                onSave: (v) {
                                  final trimmed = (v ?? '').trim();
                                  _warrantyDays = trimmed.isEmpty
                                      ? null
                                      : int.tryParse(trimmed);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _SectionCard(
                    icon: Icons.description_outlined,
                    title: 'Diagnóstico',
                    borderColor: borderColor,
                    child: Column(
                      spacing: 16,
                      children: [
                        CustomTextField(
                          semanticsIdentifier: 'proto.orderDetails.problem',
                          headerLabel: 'Problema relatado',
                          value: dc.problem,
                          readOnly: !canEdit,
                          hintText:
                              'Descreva o problema relatado pelo cliente...',
                          maxLines: 3,
                          validator: FormValidators.problem,
                          onSave: (v) => _problem = (v ?? '').trim(),
                        ),
                        CustomTextField(
                          semanticsIdentifier: 'proto.orderDetails.budget',
                          headerLabel: 'Diagnóstico / Orçamento técnico',
                          value: dc.budget ?? '',
                          readOnly: !canEdit,
                          hintText:
                              'Descreva o diagnóstico e orçamento para o conserto...',
                          maxLines: 3,
                          onSave: (v) => _budget = (v ?? '').trim(),
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final rightColumn = Column(
                spacing: 20,
                children: [
                  _SectionCard(
                    icon: Icons.attach_money,
                    title: 'Valores',
                    borderColor: borderColor,
                    child: Column(
                      spacing: 16,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 16,
                          children: [
                            Expanded(
                              child: CustomTextField(
                                semanticsIdentifier:
                                    'proto.orderDetails.budgetFee',
                                headerLabel: 'Taxa de orçamento',
                                maxLines: 1,
                                errorMaxLines: 2,
                                value:
                                    (dc.budgetFee ?? Money.zero).toBrCurrency,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: [CurrencyInputFormatter()],
                                readOnly: !canEdit,
                                validator: FormValidators.optionalMoney,
                                onSave: (v) => _budgetFee =
                                    Money.tryParseBr(v) ?? Money.zero,
                              ),
                            ),
                            Expanded(
                              child: CustomTextField(
                                semanticsIdentifier:
                                    'proto.orderDetails.serviceValue',
                                headerLabel: 'Valor do serviço',
                                maxLines: 1,
                                value: (dc.serviceValue ?? Money.zero)
                                    .toBrCurrency,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: [CurrencyInputFormatter()],
                                readOnly: !canEdit,
                                validator: FormValidators.optionalMoney,
                                onSave: (v) => _serviceValue =
                                    Money.tryParseBr(v) ?? Money.zero,
                              ),
                            ),
                          ],
                        ),
                        _BudgetFeeIndicator(
                          hasBudgetFee: (dc.budgetFee ?? Money.zero).isPositive,
                          collected: dc.computedBudgetFeeCollected,
                        ),
                      ],
                    ),
                  ),
                  _SectionCard(
                    icon: Icons.remove_red_eye_outlined,
                    title: 'Observações',
                    borderColor: borderColor,
                    child: CustomTextField(
                      semanticsIdentifier: 'proto.orderDetails.observation',
                      value: dc.observation,
                      readOnly: !canEdit,
                      hintText: 'Descreva a observação...',
                      maxLines: 3,
                      onSave: (v) => _observation = (v ?? '').trim(),
                    ),
                  ),
                  _SectionCard(
                    icon: Icons.engineering,
                    title: 'Técnico Responsável',
                    borderColor: borderColor,
                    child: CustomDropdownButtonFormField(
                      semanticsIdentifier: 'proto.orderDetails.technician',
                      headerLabel: 'Técnico',
                      initialValue:
                          OrderDetailsMockFactory.technicians.contains(
                            dc.technicianName,
                          )
                          ? dc.technicianName
                          : null,
                      hintText: dc.technicianName,
                      items: OrderDetailsMockFactory.technicians,
                      enabled: canEdit,
                      validator: FormValidators.required(
                        'Selecione um técnico',
                      ),
                      onSave: (v) => _technicianName = v,
                    ),
                  ),
                ],
              );

              if (isNarrow) {
                return Column(spacing: 20, children: [leftColumn, rightColumn]);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 20,
                children: [
                  Expanded(child: leftColumn),
                  Expanded(child: rightColumn),
                ],
              );
            },
          ),
          if (!isClosed) ...[
            Divider(color: Colors.grey.shade200, height: 1),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 12,
              children: [
                if (widget.isEditing)
                  Semantics(
                    identifier: 'proto.orderDetails.cancelEdit',
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _formKey.currentState?.reset();
                        widget.onCancelEditing();
                      },
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Cancelar'),
                    ),
                  ),
                Semantics(
                  identifier: widget.isEditing
                      ? 'proto.orderDetails.save'
                      : 'proto.orderDetails.edit',
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: WsColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    onPressed: widget.isEditing
                        ? _handleSave
                        : widget.onStartEditing,
                    icon: Icon(
                      widget.isEditing ? Icons.save_outlined : Icons.edit,
                      size: 18,
                    ),
                    label: Text(
                      widget.isEditing ? 'Salvar alterações' : 'Editar OS',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color borderColor;
  final Widget child;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.borderColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Row(
            spacing: 10,
            children: [
              Icon(icon, color: const Color(0xFF4B5563)),
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1F2937),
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

class _BudgetFeeIndicator extends StatelessWidget {
  final bool hasBudgetFee;
  final bool collected;

  const _BudgetFeeIndicator({
    required this.hasBudgetFee,
    required this.collected,
  });

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String label, Color color) = switch ((
      hasBudgetFee,
      collected,
    )) {
      (false, _) => (
        Icons.remove_circle_outline,
        'Sem taxa de orçamento',
        Colors.grey.shade600,
      ),
      (true, true) => (
        Icons.check_circle_outline,
        'Taxa de orçamento coletada',
        Colors.green.shade700,
      ),
      (true, false) => (
        Icons.info_outline,
        'Taxa de orçamento pendente',
        Colors.orange.shade700,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        spacing: 10,
        children: [
          Icon(icon, size: 18, color: color),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w600, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
