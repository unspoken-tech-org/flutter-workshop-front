import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/phone_number_formatter.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_field_label.dart';

class SecondaryPhoneFormField extends StatelessWidget {
  final String? name;
  final String? number;
  final String? headerLabel;
  final bool readOnly;
  final String? semanticsPrefix;

  final void Function(PhoneFieldParameters? value)? onSaved;

  const SecondaryPhoneFormField({
    super.key,
    this.name,
    this.number,
    this.headerLabel,
    this.readOnly = false,
    this.semanticsPrefix,
    this.onSaved,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (headerLabel != null) WsFieldLabel(headerLabel!),
        FormField<PhoneFieldParameters>(
          initialValue: PhoneFieldParameters(name: name, number: number),
          onSaved: onSaved,
          validator: (value) => FormValidators.optionalPhone(value?.number),
          builder: (FormFieldState<PhoneFieldParameters> state) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  flex: 2,
                  child: Semantics(
                    identifier: semanticsPrefix == null
                        ? null
                        : '$semanticsPrefix.name',
                    child: TextFormField(
                      initialValue: name,
                      readOnly: readOnly,
                      keyboardType: TextInputType.name,
                      decoration: WsFieldDecoration.standard(
                        labelText: 'Nome secundário (opcional)',
                        enabled: !readOnly,
                      ),
                      style: WsFieldDecoration.valueTextStyle(
                        enabled: !readOnly,
                      ),
                      onChanged: (value) {
                        state.didChange(
                          PhoneFieldParameters(
                            name: value,
                            number: state.value?.number,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Flexible(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        identifier: semanticsPrefix == null
                            ? null
                            : '$semanticsPrefix.number',
                        child: TextFormField(
                          initialValue: number,
                          readOnly: readOnly,
                          inputFormatters: [PhoneNumberFormatter()],
                          keyboardType: TextInputType.phone,
                          decoration: WsFieldDecoration.standard(
                            labelText: 'Telefone',
                            enabled: !readOnly,
                          ),
                          style: WsFieldDecoration.monoValueStyle,
                          onChanged: (value) {
                            state.didChange(
                              PhoneFieldParameters(
                                name: state.value?.name,
                                number: value,
                              ),
                            );
                          },
                        ),
                      ),
                      if (state.hasError)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0, left: 12.0),
                          child: Text(
                            state.errorText!,
                            style: WsFieldDecoration.errorStyle,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class PhoneFieldParameters {
  final String? name;
  final String? number;

  PhoneFieldParameters({this.name, this.number});
}
