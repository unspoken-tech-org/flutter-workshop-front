import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/widgets/multi_select_color_field.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/models/new_order_mock_data.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_dropdown_button_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';

class DeviceStepSection extends StatefulWidget {
  final MockCustomer customer;
  final List<MockPhysicalDevice> customerDevices;
  final MockPhysicalDevice? selectedDevice;
  final NewDeviceDraft? newDeviceDraft;
  final bool showNewDeviceForm;
  final void Function(MockPhysicalDevice device) onSelectExistingDevice;
  final void Function(MockPhysicalDevice sourceDevice) onCloneDevice;
  final VoidCallback onOpenBlankNewDevice;
  final VoidCallback onCancelNewDevice;
  final void Function(NewDeviceDraft draft) onConfirmNewDevice;
  final VoidCallback onBackToCustomer;

  const DeviceStepSection({
    super.key,
    required this.customer,
    required this.customerDevices,
    required this.selectedDevice,
    required this.newDeviceDraft,
    required this.showNewDeviceForm,
    required this.onSelectExistingDevice,
    required this.onCloneDevice,
    required this.onOpenBlankNewDevice,
    required this.onCancelNewDevice,
    required this.onConfirmNewDevice,
    required this.onBackToCustomer,
  });

  @override
  State<DeviceStepSection> createState() => _DeviceStepSectionState();
}

class _DeviceStepSectionState extends State<DeviceStepSection> {
  final _formKey = GlobalKey<FormState>();
  final _modelController = TextEditingController();
  final _labelController = TextEditingController();
  final _serialController = TextEditingController();
  final _physicalNotesController = TextEditingController();

  String? _selectedType;
  String? _selectedBrand;
  List<ColorModel> _selectedColors = [];
  final List<ColorModel> _colorSuggestions = List<ColorModel>.from(
    NewOrderMockData.availableColorModels,
  );

  @override
  void initState() {
    super.initState();
    _syncFromDraft(widget.newDeviceDraft);
  }

  @override
  void didUpdateWidget(covariant DeviceStepSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.newDeviceDraft != oldWidget.newDeviceDraft ||
        (widget.showNewDeviceForm && !oldWidget.showNewDeviceForm)) {
      _syncFromDraft(widget.newDeviceDraft);
    }
  }

  ColorModel _resolveColorModel(String name) {
    for (final item in _colorSuggestions) {
      if (item.color.toLowerCase() == name.toLowerCase()) return item;
    }
    final created = ColorModel(
      idColor: _colorSuggestions.length + 100,
      color: name,
    );
    _colorSuggestions.add(created);
    return created;
  }

  void _syncFromDraft(NewDeviceDraft? draft) {
    if (draft == null) {
      _selectedType = null;
      _selectedBrand = null;
      _selectedColors = [];
      _modelController.clear();
      _labelController.clear();
      _serialController.clear();
      _physicalNotesController.clear();
      return;
    }
    _selectedType = NewOrderMockData.deviceTypes.contains(draft.type)
        ? draft.type
        : null;
    _selectedBrand = NewOrderMockData.deviceBrands.contains(draft.brand)
        ? draft.brand
        : null;
    _selectedColors = draft.colors.map(_resolveColorModel).toList();
    _modelController.text = draft.model;
    _labelController.text = draft.label;
    _serialController.text = draft.serialNumber;
    _physicalNotesController.text = draft.physicalNotes;
  }

  @override
  void dispose() {
    _modelController.dispose();
    _labelController.dispose();
    _serialController.dispose();
    _physicalNotesController.dispose();
    super.dispose();
  }

  void _submitNewDevice() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final draft = NewDeviceDraft(
      type: _selectedType ?? '',
      brand: _selectedBrand ?? '',
      model: _modelController.text.trim(),
      colors: _selectedColors.map((c) => c.color).toList(),
      label: _labelController.text.trim(),
      serialNumber: _serialController.text.trim(),
      physicalNotes: _physicalNotesController.text.trim(),
      clonedFromExisting: widget.newDeviceDraft?.clonedFromExisting ?? false,
      sourceApCode: widget.newDeviceDraft?.sourceApCode,
    );
    widget.onConfirmNewDevice(draft);
  }

  @override
  Widget build(BuildContext context) {
    final isCloned = widget.newDeviceDraft?.clonedFromExisting ?? false;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 560;
              final header = Row(
                spacing: 8,
                children: [
                  const Icon(Icons.devices_other_outlined),
                  Expanded(
                    child: Text(
                      'Passo 2 — Aparelho de ${widget.customer.name}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              );
              final actions = Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Semantics(
                    identifier: 'proto.newOrder.backToStep1',
                    child: TextButton.icon(
                      onPressed: widget.onBackToCustomer,
                      icon: const Icon(Icons.arrow_back, size: 18),
                      label: const Text('Trocar cliente'),
                    ),
                  ),
                  if (!widget.showNewDeviceForm)
                    Semantics(
                      identifier: 'proto.newOrder.openNewDeviceForm',
                      child: ElevatedButton.icon(
                        onPressed: widget.onOpenBlankNewDevice,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black87,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Cadastrar novo aparelho'),
                      ),
                    ),
                ],
              );

              if (isCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [header, actions],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: header),
                  actions,
                ],
              );
            },
          ),
          if (!widget.showNewDeviceForm) ...[
            if (widget.customerDevices.isEmpty)
              _EmptyDevicesNotice(onAddNew: widget.onOpenBlankNewDevice)
            else
              Column(
                spacing: 12,
                children: widget.customerDevices
                    .map(
                      (device) => _PhysicalDeviceCard(
                        device: device,
                        isSelected:
                            widget.selectedDevice?.apCode == device.apCode,
                        onSelect: () => widget.onSelectExistingDevice(device),
                        onClone: () => widget.onCloneDevice(device),
                      ),
                    )
                    .toList(),
              ),
          ] else ...[
            if (isCloned)
              _ClonedDeviceNoticeBanner(
                sourceApCode: widget.newDeviceDraft?.sourceApCode ?? '',
              ),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 560;
                      final typeField = CustomDropdownButtonFormField(
                        semanticsIdentifier: 'proto.newOrder.newDeviceType',
                        headerLabel: 'Tipo do Aparelho *',
                        hintText: 'Selecione o tipo',
                        items: NewOrderMockData.deviceTypes,
                        initialValue: _selectedType,
                        onChanged: (v) => setState(() => _selectedType = v),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Selecione o tipo'
                            : null,
                      );
                      final brandField = CustomDropdownButtonFormField(
                        semanticsIdentifier: 'proto.newOrder.newDeviceBrand',
                        headerLabel: 'Marca *',
                        hintText: 'Selecione a marca',
                        items: NewOrderMockData.deviceBrands,
                        initialValue: _selectedBrand,
                        onChanged: (v) => setState(() => _selectedBrand = v),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Selecione a marca'
                            : null,
                      );
                      final modelField = CustomTextField(
                        semanticsIdentifier: 'proto.newOrder.newDeviceModel',
                        controller: _modelController,
                        headerLabel: 'Modelo *',
                        hintText: 'Ex: HP1640 / GBH 2-24 D',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Informe o modelo'
                            : null,
                      );

                      if (isCompact) {
                        return Column(
                          spacing: 12,
                          children: [typeField, brandField, modelField],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          Expanded(child: typeField),
                          Expanded(child: brandField),
                          Expanded(child: modelField),
                        ],
                      );
                    },
                  ),
                  MultiSelectColorField(
                    semanticsIdentifier: 'proto.newOrder.newDeviceColors',
                    headerLabelText: 'Cores do Aparelho *',
                    hintText: 'Pesquisar ou adicionar cor...',
                    suggestions: _colorSuggestions,
                    selectedColors: _selectedColors,
                    onCreateColor: (name) async {
                      final created = _resolveColorModel(name.trim());
                      return created;
                    },
                    onColorAdded: (color) {
                      if (_selectedColors.any(
                        (c) =>
                            c.color.toLowerCase() == color.color.toLowerCase(),
                      )) {
                        return;
                      }
                      setState(() => _selectedColors.add(color));
                    },
                    onColorRemoved: (color) {
                      setState(() {
                        _selectedColors.removeWhere(
                          (c) =>
                              c.color.toLowerCase() ==
                              color.color.toLowerCase(),
                        );
                      });
                    },
                    fieldValidator: (colors) {
                      if (colors.isEmpty) {
                        return 'Selecione ao menos uma cor';
                      }
                      return null;
                    },
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 560;
                      final highlightBorder = isCloned
                          ? Colors.amber.shade700
                          : null;
                      final labelField = CustomTextField(
                        semanticsIdentifier: 'proto.newOrder.newDeviceLabel',
                        controller: _labelController,
                        headerLabel: isCloned
                            ? 'Identificação / Etiqueta (diferencie este aparelho) *'
                            : 'Identificação / Etiqueta física *',
                        hintText: 'Ex: Fita azul no cabo / Equipe 03',
                        icon: Icons.label_outline,
                        selectedBorderColor: highlightBorder,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Informe uma identificação física'
                            : null,
                      );
                      final serialField = CustomTextField(
                        semanticsIdentifier: 'proto.newOrder.newDeviceSerial',
                        controller: _serialController,
                        headerLabel: isCloned
                            ? 'Número de Série (recomendado para diferenciar)'
                            : 'Número de Série (opcional)',
                        hintText: 'Ex: MK-2026-99104',
                        icon: Icons.qr_code_2,
                        selectedBorderColor: highlightBorder,
                      );

                      if (isCompact) {
                        return Column(
                          spacing: 12,
                          children: [labelField, serialField],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          Expanded(child: labelField),
                          Expanded(child: serialField),
                        ],
                      );
                    },
                  ),
                  CustomTextField(
                    semanticsIdentifier: 'proto.newOrder.newDeviceNotes',
                    controller: _physicalNotesController,
                    headerLabel: 'Observações físicas / estado da carcaça',
                    hintText:
                        'Ex: Riscos na lateral esquerda, cabo sem plugue original',
                    maxLines: 2,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    spacing: 12,
                    children: [
                      Semantics(
                        identifier: 'proto.newOrder.cancelNewDevice',
                        child: OutlinedButton(
                          onPressed: widget.onCancelNewDevice,
                          child: const Text('Voltar à lista'),
                        ),
                      ),
                      Semantics(
                        identifier: 'proto.newOrder.confirmNewDevice',
                        child: ElevatedButton.icon(
                          onPressed: _submitNewDevice,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black87,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: const Icon(Icons.arrow_forward, size: 18),
                          label: const Text('Usar novo aparelho e avançar'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PhysicalDeviceCard extends StatelessWidget {
  final MockPhysicalDevice device;
  final bool isSelected;
  final VoidCallback onSelect;
  final VoidCallback onClone;

  const _PhysicalDeviceCard({
    required this.device,
    required this.isSelected,
    required this.onSelect,
    required this.onClone,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'proto.newOrder.deviceCard.${device.apCode}',
      child: HoverableCard(
        onTap: onSelect,
        padding: const EdgeInsets.all(16),
        color: isSelected ? WsColors.primaryTint.withAlpha(80) : Colors.white,
        borderSide: BorderSide(
          color: isSelected ? WsColors.primary : const Color(0xFFE0E0E0),
          width: isSelected ? 1.5 : 1,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    device.apCode,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  device.typeBrandModel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (device.inWarranty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Icon(
                          Icons.verified_outlined,
                          size: 14,
                          color: Colors.green.shade800,
                        ),
                        Text(
                          'Dentro da garantia',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ...device.colors.map(
                  (c) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Text(c, style: const TextStyle(fontSize: 12)),
                  ),
                ),
                if (device.serialNumber != null)
                  Text(
                    'S/N: ${device.serialNumber}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
              ],
            ),
            Row(
              spacing: 6,
              children: [
                Icon(
                  Icons.label_outline,
                  size: 16,
                  color: Colors.amber.shade800,
                ),
                Expanded(
                  child: Text(
                    'Identificação: ${device.label}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              'Estado físico: ${device.physicalNotes}',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
            if (device.lastOrder != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Text(
                  'Última OS #${device.lastOrder!.orderId} (${device.lastOrder!.dateLabel}): '
                  '${device.lastOrder!.serviceSummary} • ${device.lastOrder!.totalValue.toBrCurrency}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
                ),
              ),
            const Divider(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Semantics(
                  identifier: 'proto.newOrder.cloneDevice.${device.apCode}',
                  child: OutlinedButton.icon(
                    onPressed: onClone,
                    icon: const Icon(Icons.control_point_duplicate, size: 16),
                    label: const Text('+ Outro aparelho igual'),
                  ),
                ),
                Semantics(
                  identifier: 'proto.newOrder.selectDevice.${device.apCode}',
                  child: ElevatedButton.icon(
                    onPressed: onSelect,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black87,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Selecionar este aparelho'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ClonedDeviceNoticeBanner extends StatelessWidget {
  final String sourceApCode;

  const _ClonedDeviceNoticeBanner({required this.sourceApCode});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.shade400),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Icon(Icons.info_outline, color: Colors.amber.shade900),
          Expanded(
            child: Text(
              'Cadastro de NOVO aparelho físico baseado em $sourceApCode: '
              'esta ação cria um novo aparelho no sistema (com novo código AP-XXXX), '
              'além da nova OS. Preencha etiqueta e número de série para diferenciá-lo.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.amber.shade900,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDevicesNotice extends StatelessWidget {
  final VoidCallback onAddNew;

  const _EmptyDevicesNotice({required this.onAddNew});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        spacing: 12,
        children: [
          Text(
            'Este cliente ainda não possui aparelhos físicos cadastrados.',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          Semantics(
            identifier: 'proto.newOrder.emptyAddDevice',
            child: ElevatedButton.icon(
              onPressed: onAddNew,
              icon: const Icon(Icons.add),
              label: const Text('Cadastrar primeiro aparelho'),
            ),
          ),
        ],
      ),
    );
  }
}
