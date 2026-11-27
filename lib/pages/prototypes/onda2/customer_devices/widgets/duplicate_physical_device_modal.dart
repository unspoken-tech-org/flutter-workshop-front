import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/widgets/multi_select_color_field.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_mock_data.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

class DuplicatePhysicalDeviceResult {
  final String label;
  final String? serialNumber;
  final String? physicalNotes;
  final String colors;

  const DuplicatePhysicalDeviceResult({
    required this.label,
    this.serialNumber,
    this.physicalNotes,
    required this.colors,
  });
}

class DuplicatePhysicalDeviceModal extends StatefulWidget {
  final ProtoPhysicalDevice template;

  const DuplicatePhysicalDeviceModal({super.key, required this.template});

  static Future<DuplicatePhysicalDeviceResult?> show(
    BuildContext context, {
    required ProtoPhysicalDevice template,
  }) {
    return showDialog<DuplicatePhysicalDeviceResult>(
      context: context,
      builder: (context) => DuplicatePhysicalDeviceModal(template: template),
    );
  }

  @override
  State<DuplicatePhysicalDeviceModal> createState() =>
      _DuplicatePhysicalDeviceModalState();
}

class _DuplicatePhysicalDeviceModalState
    extends State<DuplicatePhysicalDeviceModal> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _labelController = TextEditingController();
  final TextEditingController _serialController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  late List<ColorModel> _availableColors;
  late List<ColorModel> _selectedColors;
  int _nextLocalColorId = 100;

  @override
  void initState() {
    super.initState();
    _availableColors = [...CustomerDevicesMockData.availableColors];
    _selectedColors = _parseInitialColors(widget.template.colors);
  }

  List<ColorModel> _parseInitialColors(String rawColors) {
    final parts = rawColors
        .split(RegExp(r'[/,]'))
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty);

    final result = <ColorModel>[];
    for (final part in parts) {
      final existing = _availableColors.cast<ColorModel?>().firstWhere(
        (c) => c!.color.toLowerCase() == part.toLowerCase(),
        orElse: () => null,
      );
      if (existing != null) {
        result.add(existing);
      } else {
        final created = ColorModel(idColor: _nextLocalColorId++, color: part);
        _availableColors.add(created);
        result.add(created);
      }
    }
    return result;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _serialController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<ColorModel> _onCreateColor(String name) async {
    final created = ColorModel(
      idColor: _nextLocalColorId++,
      color: name.trim(),
    );
    setState(() {
      _availableColors = [..._availableColors, created];
    });
    return created;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final label = _labelController.text.trim();
    final serial = _serialController.text.trim();
    final notes = _notesController.text.trim();
    final colorsText = _selectedColors.map((c) => c.color).join('/');

    Navigator.of(context).pop(
      DuplicatePhysicalDeviceResult(
        label: label,
        serialNumber: serial.isEmpty ? null : serial,
        physicalNotes: notes.isEmpty ? null : notes,
        colors: colorsText.isEmpty ? widget.template.colors : colorsText,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.devices_other_outlined, color: WsColors.primary),
          SizedBox(width: 8),
          Expanded(child: Text('Novo aparelho igual')),
        ],
      ),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: WsColors.primaryTint,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: WsColors.primaryBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.template.fullTitle,
                        style: WsTextStyles.h4.copyWith(
                          color: WsColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Esta ação cadastra um novo aparelho físico separado '
                        'para este cliente (e não apenas uma nova OS no '
                        '${widget.template.code}).',
                        style: WsTextStyles.caption.copyWith(
                          color: WsColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  semanticsIdentifier:
                      'proto.customerDevices.duplicateModal.label',
                  headerLabel: 'Identificação visual / Etiqueta *',
                  hintText: 'Ex.: Obra Norte, Fita azul no cabo...',
                  controller: _labelController,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe uma etiqueta para diferenciar os aparelhos.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  semanticsIdentifier:
                      'proto.customerDevices.duplicateModal.serialNumber',
                  headerLabel: 'Número de série (opcional)',
                  hintText: 'Ex.: MK-2026-9910',
                  controller: _serialController,
                ),
                const SizedBox(height: 12),
                MultiSelectColorField(
                  semanticsIdentifier:
                      'proto.customerDevices.duplicateModal.colors',
                  headerLabelText: 'Cores',
                  hintText: 'Pesquisar ou adicionar cor...',
                  suggestions: _availableColors,
                  selectedColors: _selectedColors,
                  onCreateColor: _onCreateColor,
                  onColorAdded: (color) {
                    setState(() {
                      if (!_selectedColors.any(
                        (c) =>
                            c.color.toLowerCase() == color.color.toLowerCase(),
                      )) {
                        _selectedColors = [..._selectedColors, color];
                      }
                    });
                  },
                  onColorRemoved: (color) {
                    setState(() {
                      _selectedColors = _selectedColors
                          .where(
                            (c) =>
                                c.color.toLowerCase() !=
                                color.color.toLowerCase(),
                          )
                          .toList();
                    });
                  },
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  semanticsIdentifier:
                      'proto.customerDevices.duplicateModal.physicalNotes',
                  headerLabel: 'Observações físicas (opcional)',
                  hintText: 'Ex.: Marca de tinta na lateral, sem maleta...',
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
          identifier: 'proto.customerDevices.duplicateModal.cancel',
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
        ),
        Semantics(
          identifier: 'proto.customerDevices.duplicateModal.confirm',
          child: FilledButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Criar novo aparelho'),
          ),
        ),
      ],
    );
  }
}
