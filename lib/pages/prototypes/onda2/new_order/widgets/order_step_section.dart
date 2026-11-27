import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/currency_input_formatter.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/models/new_order_mock_data.dart';
import 'package:flutter_workshop_front/widgets/customer_device/revision_chip.dart';
import 'package:flutter_workshop_front/widgets/customer_device/urgency_chip.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/searchable_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/switch_form_field.dart';

class OrderSubmissionPayload {
  final String problem;
  final List<String> accessories;
  final int warrantyDays;
  final bool hasUrgency;
  final bool isRevision;
  final String? originOrderId;
  final String notes;
  final Money? inspectionFee;

  const OrderSubmissionPayload({
    required this.problem,
    required this.accessories,
    required this.warrantyDays,
    required this.hasUrgency,
    required this.isRevision,
    this.originOrderId,
    required this.notes,
    this.inspectionFee,
  });
}

class OrderStepSection extends StatefulWidget {
  final MockCustomer customer;
  final MockPhysicalDevice? selectedDevice;
  final NewDeviceDraft? newDeviceDraft;
  final VoidCallback onChangeDeviceOrCustomer;
  final void Function(OrderSubmissionPayload payload) onSubmitOrder;

  const OrderStepSection({
    super.key,
    required this.customer,
    required this.selectedDevice,
    required this.newDeviceDraft,
    required this.onChangeDeviceOrCustomer,
    required this.onSubmitOrder,
  });

  @override
  State<OrderStepSection> createState() => _OrderStepSectionState();
}

class _OrderStepSectionState extends State<OrderStepSection> {
  final _formKey = GlobalKey<FormState>();
  final _problemController = TextEditingController();
  final _warrantyDaysController = TextEditingController(text: '90');
  final _inspectionFeeController = TextEditingController();
  final _notesController = TextEditingController();

  final List<String> _registeredAccessories = List<String>.from(
    NewOrderMockData.registeredAccessories,
  );
  final List<String> _selectedAccessories = [];
  bool _hasUrgency = false;
  bool _isRevision = false;

  @override
  void initState() {
    super.initState();
    _syncWarrantyDefaults();
  }

  @override
  void didUpdateWidget(covariant OrderStepSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDevice?.apCode != oldWidget.selectedDevice?.apCode) {
      _syncWarrantyDefaults();
    }
  }

  void _syncWarrantyDefaults() {
    final device = widget.selectedDevice;
    _isRevision = device != null && device.inWarranty;
  }

  @override
  void dispose() {
    _problemController.dispose();
    _warrantyDaysController.dispose();
    _inspectionFeeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addAccessory(String item) {
    final trimmed = item.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      if (!_registeredAccessories.any(
        (a) => a.toLowerCase() == trimmed.toLowerCase(),
      )) {
        _registeredAccessories.add(trimmed);
      }
      if (!_selectedAccessories.any(
        (a) => a.toLowerCase() == trimmed.toLowerCase(),
      )) {
        _selectedAccessories.add(trimmed);
      }
    });
  }

  void _removeAccessory(String item) {
    setState(() {
      _selectedAccessories.remove(item);
    });
  }

  void _toggleQuickSuggestion(String item) {
    setState(() {
      if (_selectedAccessories.contains(item)) {
        _selectedAccessories.remove(item);
      } else {
        _selectedAccessories.add(item);
      }
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final warrantyDays =
        int.tryParse(_warrantyDaysController.text.trim()) ?? 90;
    final device = widget.selectedDevice;
    final linkedOrderId = (_isRevision && device != null && device.inWarranty)
        ? device.lastOrder?.orderId.toString()
        : null;

    widget.onSubmitOrder(
      OrderSubmissionPayload(
        problem: _problemController.text.trim(),
        accessories: List<String>.from(_selectedAccessories),
        warrantyDays: warrantyDays,
        hasUrgency: _hasUrgency,
        isRevision: _isRevision,
        originOrderId: linkedOrderId,
        notes: _notesController.text.trim(),
        inspectionFee: Money.tryParseBr(_inspectionFeeController.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.selectedDevice;
    final draft = widget.newDeviceDraft;
    final deviceType = existing?.type ?? draft?.type ?? '';
    final contextualSuggestions = NewOrderMockData.contextualAccessoriesForType(
      deviceType,
    );

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 18,
          children: [
            const Row(
              spacing: 8,
              children: [
                Icon(Icons.assignment_outlined),
                Expanded(
                  child: Text(
                    'Passo 3 — Dados da Ordem de Serviço',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            _SelectedContextBanner(
              customer: widget.customer,
              existingDevice: existing,
              newDeviceDraft: draft,
              onChangeTap: widget.onChangeDeviceOrCustomer,
            ),
            CustomTextField(
              semanticsIdentifier: 'proto.newOrder.problemInput',
              controller: _problemController,
              headerLabel: 'Defeito relatado pelo cliente *',
              hintText:
                  'Ex: Não liga, faz barulho metálico no mandril e solta faísca',
              maxLines: 3,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Descreva o defeito relatado'
                  : null,
            ),
            _AccessoriesSelectorSection(
              deviceType: deviceType,
              contextualSuggestions: contextualSuggestions,
              registeredAccessories: _registeredAccessories,
              selectedAccessories: _selectedAccessories,
              onToggleSuggestion: _toggleQuickSuggestion,
              onAddAccessory: _addAccessory,
              onRemoveAccessory: _removeAccessory,
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 560;
                final warrantyField = CustomTextField(
                  semanticsIdentifier: 'proto.newOrder.warrantyDaysInput',
                  controller: _warrantyDaysController,
                  headerLabel: 'Prazo de garantia (dias) *',
                  hintText: '90',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  icon: Icons.verified_user_outlined,
                  validator: (v) {
                    final parsed = int.tryParse((v ?? '').trim());
                    if (parsed == null || parsed < 0) {
                      return 'Informe um número válido de dias';
                    }
                    return null;
                  },
                );
                final urgencyBox = _SwitchOptionTile(
                  title: 'Urgência',
                  subtitle: 'Priorizar atendimento na bancada.',
                  trailingLeading: UrgencyChip(hasUrgency: _hasUrgency),
                  value: _hasUrgency,
                  semanticsIdentifier: 'proto.newOrder.urgencySwitch',
                  onChanged: (v) => setState(() => _hasUrgency = v),
                );

                if (isCompact) {
                  return Column(
                    spacing: 14,
                    children: [warrantyField, urgencyBox],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 16,
                  children: [
                    Expanded(child: warrantyField),
                    Expanded(child: urgencyBox),
                  ],
                );
              },
            ),
            _RevisionWarrantySection(
              existingDevice: existing,
              isRevision: _isRevision,
              onChanged: (v) => setState(() => _isRevision = v),
            ),
            CustomTextField(
              semanticsIdentifier: 'proto.newOrder.orderNotesInput',
              controller: _notesController,
              headerLabel: 'Observações internas da OS (opcional)',
              hintText: 'Ex: Cliente pediu para ligar antes de trocar peças',
              maxLines: 2,
            ),
            CustomTextField(
              semanticsIdentifier: 'proto.newOrder.inspectionFeeInput',
              controller: _inspectionFeeController,
              headerLabel: 'Taxa de Orçamento (opcional)',
              hintText: 'Opcional — ex: R\$ 35,00 (deixe vazio se não houver)',
              icon: Icons.attach_money,
              keyboardType: TextInputType.number,
              inputFormatters: [CurrencyInputFormatter()],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Semantics(
                identifier: 'proto.newOrder.submitOrderButton',
                child: ElevatedButton.icon(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline, size: 20),
                  label: const Text(
                    'Abrir OS',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccessoriesSelectorSection extends StatelessWidget {
  final String deviceType;
  final List<String> contextualSuggestions;
  final List<String> registeredAccessories;
  final List<String> selectedAccessories;
  final void Function(String item) onToggleSuggestion;
  final void Function(String item) onAddAccessory;
  final void Function(String item) onRemoveAccessory;

  const _AccessoriesSelectorSection({
    required this.deviceType,
    required this.contextualSuggestions,
    required this.registeredAccessories,
    required this.selectedAccessories,
    required this.onToggleSuggestion,
    required this.onAddAccessory,
    required this.onRemoveAccessory,
  });

  @override
  Widget build(BuildContext context) {
    final extraSelected = selectedAccessories
        .where((item) => !contextualSuggestions.contains(item))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Text(
          deviceType.isNotEmpty
              ? 'Acessórios entregues com o aparelho (sugestões para $deviceType)'
              : 'Acessórios entregues com o aparelho',
          style: const TextStyle(
            color: Color(0xFF374151),
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...contextualSuggestions.map((item) {
              final selected = selectedAccessories.contains(item);
              return Semantics(
                identifier: 'proto.newOrder.accessoryChip.$item',
                child: FilterChip(
                  label: Text(item),
                  selected: selected,
                  selectedColor: WsColors.primaryTint,
                  onSelected: (_) => onToggleSuggestion(item),
                ),
              );
            }),
            ...extraSelected.map(
              (item) => Semantics(
                identifier: 'proto.newOrder.selectedAccessory.$item',
                child: InputChip(
                  label: Text(item),
                  backgroundColor: WsColors.primaryTint,
                  deleteIconColor: WsColors.primaryDark,
                  onDeleted: () => onRemoveAccessory(item),
                ),
              ),
            ),
          ],
        ),
        _AccessorySearchCombobox(
          registeredAccessories: registeredAccessories,
          selectedAccessories: selectedAccessories,
          onSelectOrAdd: onAddAccessory,
        ),
      ],
    );
  }
}

class _AccessoryOption {
  final int id;
  final String displayLabel;
  final String value;

  const _AccessoryOption({
    required this.id,
    required this.displayLabel,
    required this.value,
  });
}

class _AccessorySearchCombobox extends StatelessWidget {
  final List<String> registeredAccessories;
  final List<String> selectedAccessories;
  final void Function(String item) onSelectOrAdd;

  const _AccessorySearchCombobox({
    required this.registeredAccessories,
    required this.selectedAccessories,
    required this.onSelectOrAdd,
  });

  @override
  Widget build(BuildContext context) {
    return SearchableDropdownFormField<_AccessoryOption>(
      semanticsIdentifier: 'proto.newOrder.accessoryCombobox',
      hintText: 'Pesquisar acessório cadastrado ou digitar um novo...',
      clearOnAccept: true,
      getId: (item) => item.id,
      getName: (item) => item.displayLabel,
      searchFn: (query) async {
        final trimmed = query.trim();
        final lowerQuery = trimmed.toLowerCase();
        final matches = <_AccessoryOption>[];

        for (var i = 0; i < registeredAccessories.length; i++) {
          final item = registeredAccessories[i];
          if (selectedAccessories.contains(item)) continue;
          if (lowerQuery.isEmpty || item.toLowerCase().contains(lowerQuery)) {
            matches.add(
              _AccessoryOption(id: i + 1, displayLabel: item, value: item),
            );
          }
        }

        final exactExists =
            registeredAccessories.any((a) => a.toLowerCase() == lowerQuery) ||
            selectedAccessories.any((a) => a.toLowerCase() == lowerQuery);

        if (trimmed.isNotEmpty && !exactExists) {
          matches.add(
            _AccessoryOption(
              id: -1,
              displayLabel: 'Adicionar novo: "$trimmed"',
              value: trimmed,
            ),
          );
        }

        return matches;
      },
      onAccept: (option) => onSelectOrAdd(option.value),
    );
  }
}

class _RevisionWarrantySection extends StatelessWidget {
  final MockPhysicalDevice? existingDevice;
  final bool isRevision;
  final void Function(bool value) onChanged;

  const _RevisionWarrantySection({
    required this.existingDevice,
    required this.isRevision,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final inWarranty = existingDevice?.inWarranty ?? false;
    final lastOrder = existingDevice?.lastOrder;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: inWarranty ? Colors.green.shade300 : Colors.grey.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          _SwitchOptionTile(
            title: 'Revisão / Retorno em garantia',
            subtitle: inWarranty
                ? 'Sugerido automaticamente porque o aparelho está dentro da garantia.'
                : 'Marque se esta OS é uma revisão de serviço anterior.',
            trailingLeading: RevisionChip(revision: isRevision),
            value: isRevision,
            semanticsIdentifier: 'proto.newOrder.revisionSwitch',
            onChanged: onChanged,
          ),
          if (isRevision && inWarranty && lastOrder != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Icon(Icons.link, size: 18, color: Colors.green.shade800),
                  Expanded(
                    child: Text(
                      'Vinculada automaticamente à OS #${lastOrder.orderId} — '
                      '${lastOrder.serviceSummary} · '
                      '${lastOrder.completedAgoLabel} (dentro da garantia)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.green.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (isRevision)
            Text(
              'Marcada manualmente como revisão / retorno de serviço.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
    );
  }
}

class _SelectedContextBanner extends StatelessWidget {
  final MockCustomer customer;
  final MockPhysicalDevice? existingDevice;
  final NewDeviceDraft? newDeviceDraft;
  final VoidCallback onChangeTap;

  const _SelectedContextBanner({
    required this.customer,
    required this.existingDevice,
    required this.newDeviceDraft,
    required this.onChangeTap,
  });

  @override
  Widget build(BuildContext context) {
    final isExisting = existingDevice != null;
    final title = isExisting
        ? '${existingDevice!.apCode} • ${existingDevice!.typeBrandModel}'
        : 'Novo aparelho: ${newDeviceDraft?.type ?? ''} ${newDeviceDraft?.brand ?? ''} ${newDeviceDraft?.model ?? ''}';
    final subtitle = isExisting
        ? 'Identificação: ${existingDevice!.label}'
        : 'Identificação: ${newDeviceDraft?.label ?? ''}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WsColors.primaryTint.withAlpha(90),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WsColors.primaryBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 520;
          final info = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                'Cliente: ${customer.name} (${customer.phone})',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (existingDevice?.inWarranty ?? false)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Dentro da garantia',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.green.shade900,
                        ),
                      ),
                    ),
                ],
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ],
          );

          final changeButton = Semantics(
            identifier: 'proto.newOrder.changeCustomerOrDevice',
            child: OutlinedButton.icon(
              onPressed: onChangeTap,
              icon: const Icon(Icons.swap_horiz, size: 18),
              label: const Text('Trocar'),
            ),
          );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [info, changeButton],
            );
          }
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: info),
              const SizedBox(width: 12),
              changeButton,
            ],
          );
        },
      ),
    );
  }
}

class _SwitchOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget trailingLeading;
  final bool value;
  final String semanticsIdentifier;
  final void Function(bool value) onChanged;

  const _SwitchOptionTile({
    required this.title,
    required this.subtitle,
    required this.trailingLeading,
    required this.value,
    required this.semanticsIdentifier,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Row(
                spacing: 8,
                children: [
                  trailingLeading,
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
        SwitchFormField(
          semanticsIdentifier: semanticsIdentifier,
          initialValue: value,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
