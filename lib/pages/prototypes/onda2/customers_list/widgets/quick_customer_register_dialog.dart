import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/cpf_formatter.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/phone_number_formatter.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/models/customers_list_mock_data.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_dropdown_button_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/shared/secondary_phones_widget.dart';

class QuickCustomerRegisterDialog extends StatefulWidget {
  final int nextCustomerId;

  const QuickCustomerRegisterDialog({super.key, required this.nextCustomerId});

  @override
  State<QuickCustomerRegisterDialog> createState() =>
      _QuickCustomerRegisterDialogState();
}

class _QuickCustomerRegisterDialogState
    extends State<QuickCustomerRegisterDialog> {
  final _formKey = GlobalKey<FormState>();
  int _phonesResetCount = 0;

  String _name = '';
  String _cpf = '';
  String _gender = '';
  String _email = '';
  String _mainPhone = '';
  final List<({String name, String number})> _secondaryPhones = [];

  void _clear() {
    _formKey.currentState?.reset();
    setState(() {
      _name = '';
      _cpf = '';
      _gender = '';
      _email = '';
      _mainPhone = '';
      _secondaryPhones.clear();
      _phonesResetCount++;
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _secondaryPhones.clear();
    _formKey.currentState?.save();

    final created = MockCustomerListItem(
      customerId: widget.nextCustomerId,
      name: _name.trim(),
      cpf: BrFormat.digitsOnly(_cpf),
      mainPhone: BrFormat.digitsOnly(_mainPhone),
      email: _email.trim().isEmpty ? null : _email.trim(),
      gender: _gender,
      secondaryPhones: List.unmodifiable(_secondaryPhones),
    );
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 20,
                    backgroundColor: WsColors.primaryTint,
                    foregroundColor: WsColors.primaryDark,
                    child: Icon(Icons.person_add_alt_1_outlined),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        const Text(
                          'Adicionar Cliente',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Preencha os dados cadastrais para registrar um novo cliente.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    identifier: 'proto.customersList.register.close',
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      tooltip: 'Fechar',
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: Colors.grey.shade200),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 16,
                    children: [
                      CustomTextField(
                        semanticsIdentifier:
                            'proto.customersList.register.name',
                        fieldLabel: 'Nome',
                        validator: FormValidators.name,
                        onSave: (value) => _name = value ?? '',
                      ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isCompact = constraints.maxWidth < 460;
                          final cpfField = CustomTextField(
                            semanticsIdentifier:
                                'proto.customersList.register.cpf',
                            fieldLabel: 'CPF',
                            inputFormatters: [CpfFormatter()],
                            validator: FormValidators.cpf,
                            onSave: (value) => _cpf = value ?? '',
                          );
                          final genderField = CustomDropdownButtonFormField(
                            semanticsIdentifier:
                                'proto.customersList.register.gender',
                            fieldLabel: 'Sexo',
                            items: const ['Masculino', 'Feminino', 'Outro'],
                            validator: FormValidators.required(
                              'Por favor, selecione o sexo',
                            ),
                            onSave: (value) => _gender = value,
                          );
                          if (isCompact) {
                            return Column(
                              spacing: 16,
                              children: [cpfField, genderField],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 12,
                            children: [
                              Expanded(child: cpfField),
                              Expanded(child: genderField),
                            ],
                          );
                        },
                      ),
                      CustomTextField(
                        semanticsIdentifier:
                            'proto.customersList.register.email',
                        fieldLabel: 'Email (opcional)',
                        keyboardType: TextInputType.emailAddress,
                        validator: FormValidators.optionalEmail,
                        onSave: (value) => _email = value ?? '',
                      ),
                      CustomTextField(
                        semanticsIdentifier:
                            'proto.customersList.register.mainPhone',
                        fieldLabel: 'Telefone Principal',
                        inputFormatters: [PhoneNumberFormatter()],
                        keyboardType: TextInputType.phone,
                        validator: FormValidators.mainPhone,
                        onSave: (value) => _mainPhone = value ?? '',
                      ),
                      Divider(height: 8, color: Colors.grey.shade200),
                      SecondaryPhonesWidget(
                        key: ValueKey(
                          'proto_secondary_phones_$_phonesResetCount',
                        ),
                        isEditing: true,
                        onSaved: (value) {
                          if (value == null) return;
                          final number = value.number ?? '';
                          final name = value.name ?? '';
                          if (number.trim().isNotEmpty ||
                              name.trim().isNotEmpty) {
                            _secondaryPhones.add((name: name, number: number));
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: Colors.grey.shade200),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  Semantics(
                    identifier: 'proto.customersList.register.cancel',
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  Semantics(
                    identifier: 'proto.customersList.register.clear',
                    child: OutlinedButton(
                      onPressed: _clear,
                      child: const Text('Limpar'),
                    ),
                  ),
                  Semantics(
                    identifier: 'proto.customersList.register.submit',
                    child: ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black87,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Cadastrar'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
