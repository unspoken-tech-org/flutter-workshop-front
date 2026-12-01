import 'package:flutter/material.dart';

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
        if (headerLabel != null) ...[
          Text(
            headerLabel!,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF374151),
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Semantics(
          identifier: semanticsIdentifier,
          child: DropdownButtonFormField<String>(
            initialValue: initialValue,
            decoration: InputDecoration(
              labelText: fieldLabel,
              hintText: hintText,
              hintStyle: const TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 14,
              ),
              contentPadding: contentPadding,
              errorMaxLines: errorMaxLines,
              border: const OutlineInputBorder(),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
                borderSide: BorderSide(color: Colors.blue.shade300, width: 1.5),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            dropdownColor: Colors.white,
            isExpanded: true,
            borderRadius: BorderRadius.circular(8),
            items: items
                .map(
                  (item) => DropdownMenuItem(
                    value: item,
                    child: Semantics(
                      identifier: semanticsIdentifier == null
                          ? null
                          : '$semanticsIdentifier.$item',
                      child: Text(
                        item,
                        style: const TextStyle(
                          color: Color(0xFF1F2937),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
            style: const TextStyle(color: Color(0xFF1F2937), fontSize: 14),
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
