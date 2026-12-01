import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/widgets/multi_select_color_field.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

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
  late List<ColorModel> _allColors;
  late List<ColorModel> _selectedColors;
  int _nextColorId = 100;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.device.label);
    _serialController = TextEditingController(text: widget.device.serialNumber);
    _notesController = TextEditingController(text: widget.device.physicalNotes);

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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: WsColors.surface,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width < 560 ? width : 520),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 14,
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: WsColors.primaryTint,
                      foregroundColor: WsColors.primary,
                      child: Icon(Icons.devices_other, size: 22),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(
                            'Editar aparelho físico',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            '${widget.device.code} · ${widget.device.fullName}',
                            style: const TextStyle(
                              color: WsColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      identifier: 'orderDetails.physicalDevice.close',
                      child: IconButton(
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    spacing: 14,
                    children: [
                      if (widget.orderCount > 1)
                        Semantics(
                          identifier:
                              'orderDetails.physicalDevice.multiOrderWarning',
                          container: true,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.amber.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.amber.shade300),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 8,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: Colors.amber.shade900,
                                ),
                                Expanded(
                                  child: Text(
                                    'Este aparelho tem ${widget.orderCount} OS. '
                                    'Alterações em cores e dados físicos valem '
                                    'para todas elas.',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF7A4F01),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      CustomTextField(
                        semanticsIdentifier:
                            'orderDetails.physicalDevice.label',
                        headerLabel: 'Identificação visual / Etiqueta',
                        hintText: 'Ex.: Fita amarela no cabo',
                        controller: _labelController,
                      ),
                      CustomTextField(
                        semanticsIdentifier:
                            'orderDetails.physicalDevice.serial',
                        headerLabel: 'Número de série',
                        hintText: 'Ex.: SN-BR9482710',
                        controller: _serialController,
                      ),
                      MultiSelectColorField(
                        semanticsIdentifier:
                            'orderDetails.physicalDevice.colors',
                        headerLabelText: 'Cores',
                        hintText: 'Pesquisar ou adicionar cor...',
                        suggestions: _allColors,
                        selectedColors: _selectedColors,
                        getSemanticsKey: (color) =>
                            CatalogNameKey.of(color.color),
                        onCreateColor: _handleCreateColor,
                        onColorAdded: _handleColorAdded,
                        onColorRemoved: _handleColorRemoved,
                      ),
                      CustomTextField(
                        semanticsIdentifier:
                            'orderDetails.physicalDevice.notes',
                        headerLabel: 'Observações físicas do aparelho',
                        hintText: 'Avarias na carcaça, detalhes permanentes...',
                        maxLines: 3,
                        controller: _notesController,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    Semantics(
                      identifier: 'orderDetails.physicalDevice.cancel',
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    Semantics(
                      identifier: 'orderDetails.physicalDevice.save',
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: WsColors.primary,
                          minimumSize: const Size(148, 40),
                        ),
                        onPressed: _submit,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: const Text('Salvar aparelho'),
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
