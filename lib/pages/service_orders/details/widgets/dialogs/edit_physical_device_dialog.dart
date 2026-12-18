import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/models/customer_device/device_voltage.dart';
import 'package:flutter_workshop_front/widgets/form_fields/multi_select_color_field.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/device_voltage_field.dart';

/// Modal dedicado para edição dos atributos do aparelho físico (`AP-XXXX`),
/// acessível mesmo quando a OS está encerrada.
class EditPhysicalDeviceDialog extends StatefulWidget {
  final PhysicalDeviceModel device;
  final int orderCount;

  const EditPhysicalDeviceDialog({
    super.key,
    required this.device,
    this.orderCount = 1,
  });

  static Future<PhysicalDeviceModel?> show(
    BuildContext context, {
    required PhysicalDeviceModel device,
    int orderCount = 1,
  }) {
    return showDialog<PhysicalDeviceModel>(
      context: context,
      builder: (_) =>
          EditPhysicalDeviceDialog(device: device, orderCount: orderCount),
    );
  }

  @override
  State<EditPhysicalDeviceDialog> createState() =>
      _EditPhysicalDeviceDialogState();
}

class _EditPhysicalDeviceDialogState extends State<EditPhysicalDeviceDialog> {
  static const _defaultColorNames = [
    'Inox',
    'Preto',
    'Branco',
    'Prata',
    'Cinza',
    'Azul',
    'Vermelho',
    'Dourado',
    'Grafite',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelController;
  late final TextEditingController _serialController;
  late final TextEditingController _notesController;
  late DeviceVoltage? _selectedVoltage;
  late List<ColorModel> _allColors;
  late List<ColorModel> _selectedColors;
  int _nextColorId = 100;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.device.label);
    _serialController = TextEditingController(text: widget.device.serialNumber);
    _notesController = TextEditingController(text: widget.device.physicalNotes);
    _selectedVoltage = widget.device.voltage;

    _allColors = [
      for (var i = 0; i < _defaultColorNames.length; i++)
        ColorModel(idColor: i + 1, color: _defaultColorNames[i]),
    ];

    _selectedColors = [];
    for (final name in widget.device.colors) {
      final normalized = name.trim();
      if (normalized.isEmpty) continue;
      final existing = _allColors.where(
        (c) => c.color.toLowerCase() == normalized.toLowerCase(),
      );
      final model = existing.isNotEmpty
          ? existing.first
          : ColorModel(idColor: _nextColorId++, color: normalized);
      if (existing.isEmpty) {
        _allColors.add(model);
      }
      final alreadySelected = _selectedColors.any(
        (c) => c.color.toLowerCase() == model.color.toLowerCase(),
      );
      if (!alreadySelected) {
        _selectedColors.add(model);
      }
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    _serialController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<ColorModel> _handleCreateColor(String name) async {
    final normalized = name.trim();
    final created = ColorModel(idColor: _nextColorId++, color: normalized);
    setState(() {
      if (!_allColors.any(
        (c) => c.color.toLowerCase() == normalized.toLowerCase(),
      )) {
        _allColors = [..._allColors, created];
      }
    });
    return created;
  }

  void _handleColorAdded(ColorModel color) {
    final exists = _selectedColors.any(
      (c) => c.color.toLowerCase() == color.color.toLowerCase(),
    );
    if (exists) return;
    setState(() {
      _selectedColors = [..._selectedColors, color];
    });
  }

  void _handleColorRemoved(ColorModel color) {
    setState(() {
      _selectedColors = _selectedColors
          .where((c) => c.color.toLowerCase() != color.color.toLowerCase())
          .toList();
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final colors = _selectedColors.map((c) => c.color).toList();
    Navigator.of(context).pop(
      widget.device.copyWith(
        label: _labelController.text.trim(),
        serialNumber: _serialController.text.trim(),
        colors: colors.isEmpty ? widget.device.colors : colors,
        physicalNotes: _notesController.text.trim(),
        voltage: _selectedVoltage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WsDialog(
      title: 'Editar aparelho físico',
      subtitle: '${widget.device.code} · ${widget.device.fullName}',
      icon: Icons.devices_other,
      tone: WsDialogTone.primary,
      size: WsDialogSize.md,
      semanticsPrefix: 'orderDetails.physicalDevice',
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            if (widget.orderCount > 1)
              Semantics(
                identifier: 'orderDetails.physicalDevice.multiOrderWarning',
                container: true,
                child: WsDialogCallout(
                  tone: WsDialogTone.warning,
                  icon: Icons.info_outline,
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Este aparelho tem ${widget.orderCount} OS. '
                    'Alterações em cores e dados físicos valem '
                    'para todas elas.',
                    style: WsTextStyles.bodySmall.copyWith(
                      color: WsColors.warningText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            CustomTextField(
              semanticsIdentifier: 'orderDetails.physicalDevice.label',
              headerLabel: 'Identificação visual / Etiqueta',
              hintText: 'Ex.: Fita amarela no cabo',
              controller: _labelController,
            ),
            CustomTextField(
              semanticsIdentifier: 'orderDetails.physicalDevice.serial',
              headerLabel: 'Número de série',
              hintText: 'Ex.: SN-BR9482710',
              controller: _serialController,
            ),
            DeviceVoltageField(
              semanticsIdentifier: 'orderDetails.physicalDevice.voltage',
              value: _selectedVoltage,
              onChanged: (voltage) =>
                  setState(() => _selectedVoltage = voltage),
            ),
            MultiSelectColorField(
              semanticsIdentifier: 'orderDetails.physicalDevice.colors',
              headerLabelText: 'Cores',
              hintText: 'Pesquisar ou adicionar cor...',
              suggestions: _allColors,
              selectedColors: _selectedColors,
              getSemanticsKey: (color) => CatalogNameKey.of(color.color),
              onCreateColor: _handleCreateColor,
              onColorAdded: _handleColorAdded,
              onColorRemoved: _handleColorRemoved,
            ),
            CustomTextField(
              semanticsIdentifier: 'orderDetails.physicalDevice.notes',
              headerLabel: 'Observações físicas do aparelho',
              hintText: 'Avarias na carcaça, detalhes permanentes...',
              maxLines: 3,
              controller: _notesController,
            ),
          ],
        ),
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'orderDetails.physicalDevice.cancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: WsDialogAction(
        label: 'Salvar aparelho',
        icon: Icons.save_outlined,
        semanticsIdentifier: 'orderDetails.physicalDevice.save',
        onPressed: _submit,
      ),
      onClose: () => Navigator.of(context).pop(),
    );
  }
}
