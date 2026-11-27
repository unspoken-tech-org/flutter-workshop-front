import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/currency_input_formatter.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_mock_data.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/searchable_dropdown_form_field.dart';

class NewOrderForDeviceResult {
  final String problem;
  final List<String> accessories;
  final Money budgetFee;
  final int warrantyDays;
  final bool hasUrgency;
  final bool isRevision;
  final String? notes;

  const NewOrderForDeviceResult({
    required this.problem,
    required this.accessories,
    required this.budgetFee,
    required this.warrantyDays,
    required this.hasUrgency,
    required this.isRevision,
    this.notes,
  });
}

class NewOrderForDeviceModal extends StatefulWidget {
  final ProtoPhysicalDevice device;
  final DateTime referenceDate;

  const NewOrderForDeviceModal({
    super.key,
    required this.device,
    required this.referenceDate,
  });

  static Future<NewOrderForDeviceResult?> show(
    BuildContext context, {
    required ProtoPhysicalDevice device,
    required DateTime referenceDate,
  }) {
    return showDialog<NewOrderForDeviceResult>(
      context: context,
      builder: (context) =>
          NewOrderForDeviceModal(device: device, referenceDate: referenceDate),
    );
  }

  @override
  State<NewOrderForDeviceModal> createState() => _NewOrderForDeviceModalState();
}

class _NewOrderForDeviceModalState extends State<NewOrderForDeviceModal> {
  static const List<String> _knownAccessories = [
    'Bateria',
    'Carregador',
    'Maleta',
    'Prato giratório',
    'Suporte',
    'Cabo de força',
    'Mandril',
    'Empunhadura auxiliar',
    'Manual',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _problemController = TextEditingController();
  final TextEditingController _budgetFeeController = TextEditingController();
  final TextEditingController _warrantyController = TextEditingController(
    text: '90',
  );
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _accessorySearchController =
      TextEditingController();

  final List<String> _selectedAccessories = [];
  bool _hasUrgency = false;
  late bool _isRevision;

  ProtoServiceOrder? get _warrantyOriginOrder {
    for (final order in widget.device.sortedOrdersDesc) {
      if (order.isWithinWarrantyAt(widget.referenceDate)) {
        return order;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _isRevision = _warrantyOriginOrder != null;
  }

  @override
  void dispose() {
    _problemController.dispose();
    _budgetFeeController.dispose();
    _warrantyController.dispose();
    _notesController.dispose();
    _accessorySearchController.dispose();
    super.dispose();
  }

  void _addAccessory(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    final alreadyAdded = _selectedAccessories.any(
      (item) => item.toLowerCase() == trimmed.toLowerCase(),
    );
    if (!alreadyAdded) {
      setState(() {
        _selectedAccessories.add(trimmed);
      });
    }
    _accessorySearchController.clear();
  }

  void _removeAccessory(String item) {
    setState(() {
      _selectedAccessories.remove(item);
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final parsedFee = Money.tryParseBr(_budgetFeeController.text) ?? Money.zero;
    final parsedWarranty = int.tryParse(_warrantyController.text.trim()) ?? 90;
    final notesText = _notesController.text.trim();

    Navigator.of(context).pop(
      NewOrderForDeviceResult(
        problem: _problemController.text.trim(),
        accessories: List.unmodifiable(_selectedAccessories),
        budgetFee: parsedFee,
        warrantyDays: parsedWarranty,
        hasUrgency: _hasUrgency,
        isRevision: _isRevision,
        notes: notesText.isEmpty ? null : notesText,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final warrantyOrigin = _warrantyOriginOrder;
    final withinWarranty = warrantyOrigin != null;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.add_circle_outline, color: WsColors.primary),
          SizedBox(width: 8),
          Expanded(child: Text('Abrir Nova OS')),
        ],
      ),
      content: SizedBox(
        width: 580,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                _SelectedDeviceSummaryBanner(
                  device: widget.device,
                  withinWarranty: withinWarranty,
                ),
                CustomTextField(
                  semanticsIdentifier:
                      'proto.customerDevices.newOrderModal.problem',
                  headerLabel: 'Problema / Defeito *',
                  hintText: 'Descreva o defeito relatado pelo cliente...',
                  controller: _problemController,
                  maxLines: 2,
                  validator: FormValidators.problem,
                ),
                _AccessoriesComboboxField(
                  controller: _accessorySearchController,
                  knownAccessories: _knownAccessories,
                  selectedAccessories: _selectedAccessories,
                  onAddAccessory: _addAccessory,
                  onRemoveAccessory: _removeAccessory,
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: 240,
                      child: CustomTextField(
                        semanticsIdentifier:
                            'proto.customerDevices.newOrderModal.budgetFee',
                        headerLabel: 'Taxa de Orçamento (opcional)',
                        hintText: 'R\$ 0,00',
                        controller: _budgetFeeController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [CurrencyInputFormatter()],
                        validator: FormValidators.optionalMoney,
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: CustomTextField(
                        semanticsIdentifier:
                            'proto.customerDevices.newOrderModal.warrantyDays',
                        headerLabel: 'Garantia (dias)',
                        controller: _warrantyController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                    ),
                  ],
                ),
                Semantics(
                  identifier: 'proto.customerDevices.newOrderModal.urgency',
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Urgência'),
                    subtitle: const Text('Priorizar atendimento na bancada'),
                    value: _hasUrgency,
                    onChanged: (value) => setState(() => _hasUrgency = value),
                  ),
                ),
                Semantics(
                  identifier: 'proto.customerDevices.newOrderModal.revision',
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Revisão / Retorno em garantia'),
                    subtitle: Text(
                      withinWarranty
                          ? 'Vinculada automaticamente à OS #${warrantyOrigin.orderNumber} '
                                '— Entregue em ${warrantyOrigin.departureDate!.formatDate()} '
                                '(dentro da garantia)'
                          : 'Marcar como retorno de serviço anterior',
                    ),
                    value: _isRevision,
                    onChanged: (value) => setState(() => _isRevision = value),
                  ),
                ),
                CustomTextField(
                  semanticsIdentifier:
                      'proto.customerDevices.newOrderModal.notes',
                  headerLabel: 'Observação (opcional)',
                  hintText: 'Detalhes adicionais para o técnico...',
                  controller: _notesController,
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        Semantics(
          identifier: 'proto.customerDevices.newOrderModal.cancel',
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
        ),
        Semantics(
          identifier: 'proto.customerDevices.newOrderModal.confirm',
          child: FilledButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Abrir OS'),
          ),
        ),
      ],
    );
  }
}

class _SelectedDeviceSummaryBanner extends StatelessWidget {
  final ProtoPhysicalDevice device;
  final bool withinWarranty;

  const _SelectedDeviceSummaryBanner({
    required this.device,
    required this.withinWarranty,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WsColors.primaryBorder),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: WsColors.primaryBorder),
            ),
            child: Text(
              device.code,
              style: WsTextStyles.h5.copyWith(color: WsColors.primaryDark),
            ),
          ),
          Text(
            device.fullTitle,
            style: WsTextStyles.h4.copyWith(color: WsColors.primaryDark),
          ),
          if (device.label != null && device.label!.isNotEmpty)
            Text(
              '• ${device.label}',
              style: WsTextStyles.body2.copyWith(color: WsColors.primaryDark),
            ),
          if (withinWarranty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green.shade400),
              ),
              child: Text(
                'Dentro da garantia',
                style: WsTextStyles.caption.copyWith(
                  color: Colors.green.shade900,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AccessoriesComboboxField extends StatelessWidget {
  final TextEditingController controller;
  final List<String> knownAccessories;
  final List<String> selectedAccessories;
  final ValueChanged<String> onAddAccessory;
  final ValueChanged<String> onRemoveAccessory;

  const _AccessoriesComboboxField({
    required this.controller,
    required this.knownAccessories,
    required this.selectedAccessories,
    required this.onAddAccessory,
    required this.onRemoveAccessory,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        SearchableDropdownFormField<String>(
          semanticsIdentifier:
              'proto.customerDevices.newOrderModal.accessories',
          controller: controller,
          headerLabelText: 'Acessórios',
          hintText: 'Pesquisar ou digitar novo acessório...',
          clearOnAccept: true,
          searchFn: (query) async {
            final trimmed = query.trim();
            final lower = trimmed.toLowerCase();
            final available = knownAccessories
                .where(
                  (item) => !selectedAccessories.any(
                    (selected) => selected.toLowerCase() == item.toLowerCase(),
                  ),
                )
                .where(
                  (item) => lower.isEmpty || item.toLowerCase().contains(lower),
                )
                .toList();
            final existsExact =
                knownAccessories.any((item) => item.toLowerCase() == lower) ||
                selectedAccessories.any((item) => item.toLowerCase() == lower);
            if (trimmed.isNotEmpty && !existsExact) {
              available.add(trimmed);
            }
            return available;
          },
          getName: (item) => item,
          getId: (item) => item.hashCode,
          onAccept: onAddAccessory,
        ),
        if (selectedAccessories.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: selectedAccessories
                .map(
                  (item) => InputChip(
                    label: Text(item),
                    onDeleted: () => onRemoveAccessory(item),
                  ),
                )
                .toList(),
          ),
      ],
    );
  }
}
