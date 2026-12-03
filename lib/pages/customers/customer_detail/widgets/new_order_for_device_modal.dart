import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/currency_input_formatter.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/widgets/service_order/notify_customer_controls.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/searchable_dropdown_form_field.dart';

class NewOrderForDeviceResult {
  final String problem;
  final List<String> accessories;
  final Money budgetFee;
  final int warrantyDays;
  final bool hasUrgency;
  final bool isRevision;
  final int? originOrderId;
  final String? notes;

  /// `null` quando o template de abertura está desativado (opção oculta).
  final bool? notifyCustomer;
  final int? notifyPhoneId;

  const NewOrderForDeviceResult({
    this.notifyCustomer,
    this.notifyPhoneId,
    required this.problem,
    required this.accessories,
    required this.budgetFee,
    required this.warrantyDays,
    required this.hasUrgency,
    required this.isRevision,
    this.originOrderId,
    this.notes,
  });
}

class NewOrderForDeviceModal extends StatefulWidget {
  final CustomerDeviceSummary device;

  /// Mostra "Enviar confirmação por WhatsApp" (template
  /// `SERVICE_ORDER_CREATED` habilitado), igual à Nova OS (WORKS-20).
  final bool canNotify;
  final List<CustomerPhones> customerPhones;

  const NewOrderForDeviceModal({
    super.key,
    required this.device,
    this.canNotify = false,
    this.customerPhones = const [],
  });

  static Future<NewOrderForDeviceResult?> show(
    BuildContext context, {
    required CustomerDeviceSummary device,
    bool canNotify = false,
    List<CustomerPhones> customerPhones = const [],
  }) {
    return showDialog<NewOrderForDeviceResult>(
      context: context,
      builder: (context) => NewOrderForDeviceModal(
        device: device,
        canNotify: canNotify,
        customerPhones: customerPhones,
      ),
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
  bool _notify = true;
  int? _notifyPhoneId;

  bool get _withinWarranty => widget.device.inWarranty == true;

  @override
  void initState() {
    super.initState();
    _isRevision = _withinWarranty;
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
        originOrderId: _isRevision ? widget.device.lastOrder?.id : null,
        notes: notesText.isEmpty ? null : notesText,
        notifyCustomer: widget.canNotify ? _notify : null,
        notifyPhoneId: widget.canNotify && _notify ? _notifyPhoneId : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lastOrder = widget.device.lastOrder;
    final withinWarranty = _withinWarranty;

    return WsDialog(
      title: 'Abrir Nova OS',
      subtitle: widget.device.code,
      icon: Icons.add_circle_outline,
      semanticsPrefix: 'customerDetail.newOrderModal',
      maxWidth: WsDialog.wideMaxWidth,
      body: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            SelectedDeviceSummaryBanner(
              device: widget.device,
              withinWarranty: withinWarranty,
            ),
            CustomTextField(
              semanticsIdentifier: 'customerDetail.newOrderModal.problem',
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
                        'customerDetail.newOrderModal.budgetFee',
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
                        'customerDetail.newOrderModal.warrantyDays',
                    headerLabel: 'Garantia (dias)',
                    controller: _warrantyController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              ],
            ),
            Semantics(
              identifier: 'customerDetail.newOrderModal.urgency',
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Urgência'),
                subtitle: const Text('Priorizar atendimento na bancada'),
                value: _hasUrgency,
                onChanged: (value) => setState(() => _hasUrgency = value),
              ),
            ),
            Semantics(
              identifier: 'customerDetail.newOrderModal.revision',
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Revisão / Retorno em garantia'),
                subtitle: Text(
                  withinWarranty && lastOrder != null
                      ? 'Vinculada automaticamente à OS #${lastOrder.id}'
                            '${lastOrder.departureDate != null ? ' — Entregue em ${lastOrder.departureDate!.formatDate()}' : ''}'
                            ' (dentro da garantia)'
                      : 'Marcar como retorno de serviço anterior',
                ),
                value: _isRevision,
                onChanged: (value) => setState(() => _isRevision = value),
              ),
            ),
            CustomTextField(
              semanticsIdentifier: 'customerDetail.newOrderModal.notes',
              headerLabel: 'Observação (opcional)',
              hintText: 'Detalhes adicionais para o técnico...',
              controller: _notesController,
              maxLines: 2,
            ),
            if (widget.canNotify)
              NotifyCustomerControls(
                semanticsPrefix: 'customerDetail.newOrderModal',
                title: 'Enviar confirmação por WhatsApp ao cliente',
                notify: _notify,
                onNotifyChanged: (value) => setState(() => _notify = value),
                phones: widget.customerPhones,
                selectedPhoneId: _notifyPhoneId,
                onPhoneChanged: (value) =>
                    setState(() => _notifyPhoneId = value),
              ),
          ],
        ),
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'customerDetail.newOrderModal.cancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: WsDialogAction(
        label: 'Abrir OS',
        icon: Icons.check,
        semanticsIdentifier: 'customerDetail.newOrderModal.confirm',
        onPressed: _submit,
      ),
    );
  }
}

class SelectedDeviceSummaryBanner extends StatelessWidget {
  final CustomerDeviceSummary device;
  final bool withinWarranty;

  const SelectedDeviceSummaryBanner({
    super.key,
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
          WsDeviceCodeBadge(code: device.code),
          Text(
            device.displayName,
            style: WsTextStyles.h4.copyWith(color: WsColors.primaryDark),
          ),
          if (device.label != null && device.label!.trim().isNotEmpty)
            Text(
              '• ${device.label}',
              style: WsTextStyles.body2.copyWith(color: WsColors.primaryDark),
            ),
          if (withinWarranty) const WsWarrantyBadge(),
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
          semanticsIdentifier: 'customerDetail.newOrderModal.accessories',
          controller: controller,
          headerLabelText: 'Acessórios',
          hintText: 'Pesquisar ou digitar novo acessório...',
          clearOnAccept: true,
          getSemanticsKey: CatalogNameKey.of,
          createLabel: 'Criar novo acessório',
          onCreate: onAddAccessory,
          canCreate: (query) => !selectedAccessories.any(
            (item) => isSameCatalogName(item, query),
          ),
          searchFn: (query) async {
            final trimmed = query.trim();
            final lower = trimmed.toLowerCase();
            return knownAccessories
                .where(
                  (item) => !selectedAccessories.any(
                    (selected) => selected.toLowerCase() == item.toLowerCase(),
                  ),
                )
                .where(
                  (item) => lower.isEmpty || item.toLowerCase().contains(lower),
                )
                .toList();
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
