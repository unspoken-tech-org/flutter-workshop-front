import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';
import 'package:flutter_workshop_front/models/colors/color_model.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/widgets/form_fields/multi_select_color_field.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:material_symbols_icons/symbols.dart';

class DuplicatePhysicalDeviceResult {
  final String label;
  final String? serialNumber;
  final String? physicalNotes;
  final List<String> colors;

  const DuplicatePhysicalDeviceResult({
    required this.label,
    this.serialNumber,
    this.physicalNotes,
    required this.colors,
  });
}

class DuplicatePhysicalDeviceModal extends StatefulWidget {
  final CustomerDeviceSummary template;

  const DuplicatePhysicalDeviceModal({super.key, required this.template});

  static Future<DuplicatePhysicalDeviceResult?> show(
    BuildContext context, {
    required CustomerDeviceSummary template,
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
  int _nextLocalColorId = 1000;

  @override
  void initState() {
    super.initState();
    _selectedColors = widget.template.colors
        .map((c) => ColorModel(idColor: c.id, color: c.name))
        .toList();
    _availableColors = [..._selectedColors];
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
    final colors = _selectedColors.map((c) => c.color).toList();

    Navigator.of(context).pop(
      DuplicatePhysicalDeviceResult(
        label: label,
        serialNumber: serial.isEmpty ? null : serial,
        physicalNotes: notes.isEmpty ? null : notes,
        colors: colors.isEmpty
            ? widget.template.colors.map((c) => c.name).toList()
            : colors,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WsDialog(
      title: 'Clonar Aparelho',
      subtitle: 'Cadastra um aparelho físico separado para este cliente',
      icon: Symbols.devices_other,
      semanticsPrefix: 'customerDetail.duplicateModal',
      body: Form(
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
                    widget.template.displayName,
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
              semanticsIdentifier: 'customerDetail.duplicateModal.label',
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
              semanticsIdentifier: 'customerDetail.duplicateModal.serialNumber',
              headerLabel: 'Número de série (opcional)',
              hintText: 'Ex.: MK-2026-9910',
              controller: _serialController,
            ),
            const SizedBox(height: 12),
            MultiSelectColorField(
              semanticsIdentifier: 'customerDetail.duplicateModal.colors',
              headerLabelText: 'Cores',
              hintText: 'Pesquisar ou adicionar cor...',
              suggestions: _availableColors,
              selectedColors: _selectedColors,
              getSemanticsKey: (color) => CatalogNameKey.of(color.color),
              onCreateColor: _onCreateColor,
              onColorAdded: (color) {
                setState(() {
                  if (!_selectedColors.any(
                    (c) => c.color.toLowerCase() == color.color.toLowerCase(),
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
                            c.color.toLowerCase() != color.color.toLowerCase(),
                      )
                      .toList();
                });
              },
            ),
            const SizedBox(height: 12),
            CustomTextField(
              semanticsIdentifier:
                  'customerDetail.duplicateModal.physicalNotes',
              headerLabel: 'Observações físicas (opcional)',
              hintText: 'Ex.: Marca de tinta na lateral, sem maleta...',
              controller: _notesController,
              maxLines: 2,
            ),
          ],
        ),
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'customerDetail.duplicateModal.cancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: WsDialogAction(
        label: 'Criar novo aparelho',
        icon: Symbols.add,
        semanticsIdentifier: 'customerDetail.duplicateModal.confirm',
        onPressed: _submit,
      ),
    );
  }
}
