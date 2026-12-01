import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_field_label.dart';

class CustomDropdownButtonFormField extends StatelessWidget {
  final String? headerLabel;
  final String? fieldLabel;
  final String? hintText;
  final List<String> items;
  final String? initialValue;
  final void Function(String value)? onSave;
  final void Function(String? value)? onChanged;
  final String? Function(String? value)? validator;
  final bool enabled;
  final int errorMaxLines;

  /// Padding interno do campo. `null` mantém o padrão do `InputDecorator`;
  /// use o mesmo do `CustomTextField` next to it para alinhar as alturas.
  final EdgeInsetsGeometry? contentPadding;

  /// `Semantics.identifier` (`<page>.<element>`) for UI tests and agents.
  final String? semanticsIdentifier;

  const CustomDropdownButtonFormField({
    super.key,
    this.semanticsIdentifier,
    this.headerLabel,
    this.fieldLabel,
    this.hintText,
    required this.items,
    this.onSave,
    this.initialValue,
    this.validator,
    this.onChanged,
    this.enabled = true,
    this.errorMaxLines = 1,
    this.contentPadding,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (headerLabel != null) WsFieldLabel(headerLabel!),
        Semantics(
          identifier: semanticsIdentifier,
          child: DropdownButtonFormField<String>(
            initialValue: initialValue,
            decoration: WsFieldDecoration.standard(
              labelText: fieldLabel,
              hintText: hintText,
              contentPadding: contentPadding,
              errorMaxLines: errorMaxLines,
              enabled: enabled,
            ),
            dropdownColor: WsColors.surface,
            isExpanded: true,
            borderRadius: BorderRadius.circular(WsRadius.sm),
            items: items
                .map(
                  (item) => DropdownMenuItem(
                    value: item,
                    child: Semantics(
                      identifier: semanticsIdentifier == null
                          ? null
                          : '$semanticsIdentifier.$item',
                      child: Text(item, style: WsFieldDecoration.valueStyle),
                    ),
                  ),
                )
                .toList(),
            style: WsFieldDecoration.valueStyle,
            onChanged: !enabled ? null : (onChanged ?? (value) {}),
            validator: validator,
            onSaved: (value) {
              onSave?.call(value ?? '');
            },
          ),
        ),
      ],
    );
  }
}
