import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';

class SwitchFormField extends StatefulWidget {
  final bool? initialValue;
  final FormFieldSetter<bool>? onSaved;
  final void Function(bool value)? onChanged;
  final FormFieldValidator<bool>? validator;

  /// `Semantics.identifier` (`<page>.<element>`) for UI tests and agents.
  final String? semanticsIdentifier;

  const SwitchFormField({
    super.key,
    this.semanticsIdentifier,
    this.initialValue,
    this.onSaved,
    this.onChanged,
    this.validator,
  });

  @override
  State<SwitchFormField> createState() => _SwitchFormFieldState();
}

class _SwitchFormFieldState extends State<SwitchFormField> {
  final _key = GlobalKey<FormFieldState<bool>>();

  @override
  void didUpdateWidget(covariant SwitchFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue) {
      _key.currentState?.didChange(widget.initialValue);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormField<bool>(
      key: _key,
      initialValue: widget.initialValue ?? false,
      onSaved: widget.onSaved,
      validator: widget.validator,
      builder: (FormFieldState<bool> field) {
        return Semantics(
          identifier: widget.semanticsIdentifier,
          child: Switch(
            thumbColor: const WidgetStatePropertyAll(WsColors.surface),
            trackColor: WidgetStateProperty.resolveWith((states) {
              final active =
                  states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.focused) ||
                  states.contains(WidgetState.pressed);
              if (states.contains(WidgetState.selected)) {
                return active ? WsColors.primaryDark : WsColors.primary;
              }
              return active ? WsColors.textMuted : WsColors.borderStrong;
            }),
            trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
            splashRadius: 0,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            mouseCursor: SystemMouseCursors.click,
            materialTapTargetSize: WsTouchTarget.isMobile(context)
                ? MaterialTapTargetSize.padded
                : MaterialTapTargetSize.shrinkWrap,
            value: field.value ?? false,
            onChanged: (value) {
              field.didChange(value);
              widget.onChanged?.call(value);
            },
          ),
        );
      },
    );
  }
}
