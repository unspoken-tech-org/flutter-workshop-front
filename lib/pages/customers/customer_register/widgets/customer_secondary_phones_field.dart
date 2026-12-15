import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/phone_number_formatter.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/secondary_phone_form_field.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Telefones secundários do Cadastro de Cliente (Stitch "Cadastro de
/// Cliente"): linhas com "Nome secundário (opcional)" (5/12), "Telefone"
/// (6/12) e botão de remover (1/12), até 3 linhas.
class CustomerSecondaryPhonesField extends StatefulWidget {
  final void Function(PhoneFieldParameters?)? onSaved;
  final int maxPhones;

  /// Layout compacto do celular (Stitch "Cadastro de Cliente — Mobile"):
  /// cada telefone vira um bloco `surface-subtle` com o botão de remover ao
  /// lado do número.
  final bool compact;

  const CustomerSecondaryPhonesField({
    super.key,
    this.onSaved,
    this.maxPhones = 3,
    this.compact = false,
  });

  @override
  State<CustomerSecondaryPhonesField> createState() =>
      _CustomerSecondaryPhonesFieldState();
}

class _SecondaryPhoneEntry {
  _SecondaryPhoneEntry(this.id);

  final int id;
  final TextEditingController name = TextEditingController();
  final TextEditingController number = TextEditingController();

  void dispose() {
    name.dispose();
    number.dispose();
  }
}

class _CustomerSecondaryPhonesFieldState
    extends State<CustomerSecondaryPhonesField> {
  static const double _rowBreakpoint = 520;

  final List<_SecondaryPhoneEntry> _entries = [];
  int _nextEntryId = 0;

  @override
  void dispose() {
    for (final entry in _entries) {
      entry.dispose();
    }
    _entries.clear();
    super.dispose();
  }

  void _addPhone() {
    if (_entries.length >= widget.maxPhones) return;
    setState(() {
      _entries.add(_SecondaryPhoneEntry(_nextEntryId++));
    });
  }

  void _removePhone(int index) {
    final removed = _entries.removeAt(index);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
  }

  Widget _deleteButton(int index) {
    final compact = widget.compact;
    return Semantics(
      identifier: 'secondaryPhone.$index.delete',
      button: true,
      child: Tooltip(
        message: 'Remover telefone secundário',
        child: IconButton(
          onPressed: () => _removePhone(index),
          icon: Icon(Symbols.delete, size: compact ? 20 : 18),
          style: IconButton.styleFrom(
            fixedSize: compact ? const Size(44, 44) : const Size(36, 36),
            minimumSize: compact ? const Size(44, 44) : const Size(36, 36),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: WsColors.textMuted,
            backgroundColor: WsColors.surface,
            side: const BorderSide(color: WsColors.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(WsRadius.sm),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(int index, _SecondaryPhoneEntry entry) {
    final prefix = 'secondaryPhone.$index';
    return Semantics(
      identifier: prefix,
      child: FormField<PhoneFieldParameters>(
        initialValue: PhoneFieldParameters(),
        validator: (value) => FormValidators.optionalPhone(value?.number),
        onSaved: widget.onSaved,
        builder: (state) {
          final nameField = CustomTextField(
            semanticsIdentifier: '$prefix.name',
            headerLabel: 'Nome secundário (opcional)',
            hintText: 'Ex.: Trabalho',
            controller: entry.name,
            onChanged: (value) {
              state.didChange(
                PhoneFieldParameters(name: value, number: state.value?.number),
              );
            },
          );
          final phoneField = CustomTextField(
            semanticsIdentifier: '$prefix.number',
            headerLabel: 'Telefone',
            hintText: '(00) 00000-0000',
            controller: entry.number,
            inputFormatters: [PhoneNumberFormatter()],
            keyboardType: TextInputType.phone,
            onChanged: (value) {
              state.didChange(
                PhoneFieldParameters(name: state.value?.name, number: value),
              );
            },
          );
          final deleteButton = _deleteButton(index);
          final content = widget.compact
              ? Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: WsColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(WsRadius.sm),
                    border: Border.all(color: WsColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      nameField,
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: 8,
                        children: [
                          Expanded(child: phoneField),
                          deleteButton,
                        ],
                      ),
                    ],
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < _rowBreakpoint) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          nameField,
                          phoneField,
                          Align(
                            alignment: Alignment.centerRight,
                            child: deleteButton,
                          ),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: 12,
                      children: [
                        Expanded(flex: 5, child: nameField),
                        Expanded(flex: 6, child: phoneField),
                        deleteButton,
                      ],
                    );
                  },
                );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              content,
              if (state.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    state.errorText!,
                    style: WsFieldDecoration.errorStyle,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < _entries.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          KeyedSubtree(
            key: ValueKey(_entries[i].id),
            child: _row(i, _entries[i]),
          ),
        ],
        if (_entries.isNotEmpty) const SizedBox(height: 12),
        if (_entries.length < widget.maxPhones)
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              identifier: 'secondaryPhone.add',
              button: true,
              child: TextButton(
                onPressed: _addPhone,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  minimumSize: Size(0, widget.compact ? 44 : 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: WsTextStyles.bodySm.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: const Text('+ Adicionar telefone secundário'),
              ),
            ),
          ),
      ],
    );
  }
}
