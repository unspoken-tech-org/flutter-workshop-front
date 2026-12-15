import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_picker.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_field_label.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';

const _prefix = 'orderDetails.photos.sheet';

/// Escolhas do diálogo "Nova foto".
class PhotoCaptureRequest {
  const PhotoCaptureRequest({
    required this.category,
    required this.technicianName,
    required this.source,
  });

  final PhotoCategory category;
  final String technicianName;
  final PhotoSource source;
}

/// Diálogo "Nova foto": categoria, técnico (pré-preenchido com o da OS e
/// obrigatório) e Câmera ou Galeria. Devolve `null` se fechado.
class PhotoCaptureSheet extends StatefulWidget {
  const PhotoCaptureSheet({
    super.key,
    required this.technicians,
    this.initialTechnicianName,
  });

  final List<String> technicians;
  final String? initialTechnicianName;

  static Future<PhotoCaptureRequest?> show(
    BuildContext context, {
    required List<String> technicians,
    String? initialTechnicianName,
  }) {
    return showDialog<PhotoCaptureRequest>(
      context: context,
      builder: (_) => PhotoCaptureSheet(
        technicians: technicians,
        initialTechnicianName: initialTechnicianName,
      ),
    );
  }

  @override
  State<PhotoCaptureSheet> createState() => _PhotoCaptureSheetState();
}

class _PhotoCaptureSheetState extends State<PhotoCaptureSheet> {
  final _formKey = GlobalKey<FormState>();
  PhotoCategory _category = PhotoCategory.entrada;
  String? _technician;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTechnicianName?.trim();
    _technician = initial != null && widget.technicians.contains(initial)
        ? initial
        : null;
  }

  void _submit(PhotoSource source) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      PhotoCaptureRequest(
        category: _category,
        technicianName: _technician!,
        source: source,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WsDialog(
      title: 'Nova foto',
      icon: Icons.photo_camera_outlined,
      size: WsDialogSize.sm,
      semanticsPrefix: _prefix,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WsFieldLabel('Categoria'),
                const SizedBox(height: WsSpacing.xs),
                Wrap(
                  spacing: WsSpacing.sm,
                  runSpacing: WsSpacing.sm,
                  children: [
                    for (final category in PhotoCategory.values)
                      _CategoryChip(
                        category: category,
                        selected: category == _category,
                        onTap: () => setState(() => _category = category),
                      ),
                  ],
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WsDropdownFormField<String>(
                  semanticsIdentifier: '$_prefix.technician',
                  headerLabel: 'Técnico *',
                  value: _technician,
                  hintText: 'Selecione o técnico',
                  items: [
                    for (final name in widget.technicians)
                      WsDropdownOption<String>(value: name, label: name),
                  ],
                  onChanged: (name) => setState(() => _technician = name),
                  validator: FormValidators.selected<String>(
                    'Informe o técnico',
                  ),
                ),
                const SizedBox(height: WsSpacing.xs),
                Text(
                  'Preenchido com o técnico da OS. '
                  'Obrigatório se a OS não tiver técnico.',
                  style: WsTextStyles.bodySm.copyWith(
                    fontSize: 12.5,
                    color: WsColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      secondaryAction: WsDialogAction(
        label: 'Galeria',
        icon: Icons.photo_library_outlined,
        semanticsIdentifier: '$_prefix.gallery',
        onPressed: () => _submit(PhotoSource.gallery),
      ),
      primaryAction: WsDialogAction(
        label: 'Câmera',
        icon: Icons.photo_camera_outlined,
        semanticsIdentifier: '$_prefix.camera',
        onPressed: () => _submit(PhotoSource.camera),
      ),
      onClose: () => Navigator.of(context).pop(),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final PhotoCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: '$_prefix.category.${category.dbName}',
      selected: selected,
      button: true,
      child: WsTouchTarget(
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onTap,
          borderRadius: BorderRadius.circular(WsRadius.pill),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: selected ? WsColors.primaryTint : WsColors.surface,
              borderRadius: BorderRadius.circular(WsRadius.pill),
              border: Border.all(
                color: selected ? WsColors.primaryBorder : WsColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (selected)
                  const Icon(
                    Icons.check,
                    size: 16,
                    color: WsColors.primaryDark,
                  ),
                Text(
                  category.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? WsColors.primaryDark
                        : WsColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
