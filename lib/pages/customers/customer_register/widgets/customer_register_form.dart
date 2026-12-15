import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/cpf_cnpj_formatter.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/phone_number_formatter.dart';
import 'package:flutter_workshop_front/core/validators/cnpj_validator.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/customer/input_customer.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/controllers/customer_register_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/widgets/customer_secondary_phones_field.dart';
import 'package:flutter_workshop_front/utils/customer_gender_util.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_section_card.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_dropdown_button_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

class CustomerRegisterForm extends StatefulWidget {
  /// Layout compacto do celular (Stitch "Cadastro de Cliente — Mobile"):
  /// subtítulo sem título repetido, 3 cards com campos em 1 coluna e sem o
  /// rodapé interno (a página renderiza o rodapé fixo Limpar/Cadastrar).
  final bool compact;

  const CustomerRegisterForm({super.key, this.compact = false});

  @override
  State<CustomerRegisterForm> createState() => CustomerRegisterFormState();
}

class CustomerRegisterFormState extends State<CustomerRegisterForm> {
  static const double _twoColumnBreakpoint = 600;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _cpfController = TextEditingController();
  final _emailController = TextEditingController();
  final _mainPhoneController = TextEditingController();
  final _notesController = TextEditingController();

  InputCustomer _inputCustomer = InputCustomer.empty();
  String? _selectedGender;
  // CNPJ é pessoa jurídica: o campo "Sexo" some e não é enviado.
  bool _documentIsCnpj = false;
  // Mudar a key recria o CustomerSecondaryPhonesField e o Dropdown,
  // descartando os campos dinâmicos e o valor selecionado no reset.
  int _resetCount = 0;

  @override
  void dispose() {
    _nameController.dispose();
    _cpfController.dispose();
    _emailController.dispose();
    _mainPhoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> onSave(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;
    final customerController = context.read<CustomerRegisterController>();

    _inputCustomer = _inputCustomer.copyWith(phones: []);
    _formKey.currentState?.save();
    if (_documentIsCnpj) {
      _inputCustomer = _inputCustomer.copyWith(gender: null);
    }

    final newCustomerId = await customerController.createCustomer(
      _inputCustomer,
    );

    if (newCustomerId != null && context.mounted) {
      _clear();
      unawaited(
        WsNavigator.pushCustomerDetail(context, newCustomerId, replaced: true),
      );
    }
  }

  /// Limpa o formulário (usado pelo rodapé fixo do celular).
  void clear() => _clear();

  /// Valida e envia o cadastro (usado pelo rodapé fixo do celular).
  Future<void> submit(BuildContext context) => onSave(context);

  void _clear() {
    _formKey.currentState?.reset();
    _nameController.clear();
    _cpfController.clear();
    _emailController.clear();
    _mainPhoneController.clear();
    _notesController.clear();
    setState(() {
      _inputCustomer = InputCustomer.empty();
      _selectedGender = null;
      _documentIsCnpj = false;
      _resetCount++;
    });
  }

  Widget _buildNameField() {
    return CustomTextField(
      semanticsIdentifier: 'customerRegister.name',
      headerLabel: 'Nome completo *',
      hintText: 'Ex.: Maria da Silva',
      controller: _nameController,
      validator: FormValidators.name,
      onSave: (value) {
        _inputCustomer = _inputCustomer.copyWith(name: value);
      },
    );
  }

  Widget _buildCpfField() {
    return CustomTextField(
      semanticsIdentifier: 'customerRegister.cpf',
      headerLabel: 'CPF/CNPJ *',
      hintText: '000.000.000-00 ou 00.000.000/0000-00',
      controller: _cpfController,
      inputFormatters: [CpfCnpjFormatter()],
      validator: FormValidators.cpfCnpj,
      onChanged: _handleDocumentChanged,
      onSave: (value) {
        final document = BrFormat.normalizeDocument(value);
        _inputCustomer = _inputCustomer.copyWith(cpf: document);
      },
    );
  }

  void _handleDocumentChanged(String value) {
    final isCnpj = CnpjValidator.isValid(value);
    if (isCnpj == _documentIsCnpj) return;
    setState(() {
      _documentIsCnpj = isCnpj;
      if (isCnpj) _selectedGender = null;
    });
  }

  Widget _buildGenderField() {
    final disabled = _documentIsCnpj;
    final field = CustomDropdownButtonFormField(
      // Recriar o dropdown ao alternar CPF/CNPJ descarta um sexo escolhido
      // antes do documento virar CNPJ.
      key: ValueKey('gender_${disabled}_$_resetCount'),
      semanticsIdentifier: 'customerRegister.gender',
      headerLabel: disabled ? 'Sexo' : 'Sexo *',
      hintText: disabled ? 'Não se aplica a CNPJ' : 'Selecione',
      initialValue: _selectedGender,
      items: customerGenderItems,
      enabled: !disabled,
      validator: disabled
          ? null
          : FormValidators.required('Por favor, selecione o sexo'),
      onChanged: (value) {
        setState(() => _selectedGender = value);
      },
      onSave: (value) {
        if (disabled) return;
        _inputCustomer = _inputCustomer.copyWith(gender: value);
      },
    );
    if (!disabled) return field;
    return Tooltip(
      message:
          'CNPJ identifica pessoa jurídica, que não possui sexo. '
          'O campo fica desabilitado.',
      waitDuration: const Duration(milliseconds: 300),
      child: field,
    );
  }

  Widget _buildEmailField() {
    return CustomTextField(
      semanticsIdentifier: 'customerRegister.email',
      headerLabel: 'E-mail (opcional)',
      hintText: 'cliente@exemplo.com',
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      validator: FormValidators.optionalEmail,
      onSave: (value) {
        _inputCustomer = _inputCustomer.copyWith(email: value);
      },
    );
  }

  Widget _buildMainPhoneField() {
    return CustomTextField(
      semanticsIdentifier: 'customerRegister.mainPhone',
      headerLabel: 'Telefone principal *',
      hintText: '(00) 00000-0000',
      controller: _mainPhoneController,
      inputFormatters: [PhoneNumberFormatter()],
      keyboardType: TextInputType.phone,
      onSave: (value) {
        _inputCustomer = _inputCustomer.copyWith(
          phones: [
            ..._inputCustomer.phones,
            InputCustomerPhone(number: value ?? '', isPrimary: true),
          ],
        );
      },
      validator: FormValidators.mainPhone,
    );
  }

  Widget _buildSecondaryPhones() {
    return CustomerSecondaryPhonesField(
      key: ValueKey('secondary_phones_$_resetCount'),
      compact: widget.compact,
      onSaved: (value) {
        _inputCustomer = _inputCustomer.copyWith(
          phones: [
            ..._inputCustomer.phones,
            InputCustomerPhone(
              number: value?.number ?? '',
              name: value?.name ?? '',
              isPrimary: false,
            ),
          ],
        );
      },
    );
  }

  Widget _buildNotesField() {
    return CustomTextField(
      semanticsIdentifier: 'customerRegister.notes',
      headerLabel: 'Observação do cliente (opcional)',
      hintText: 'Ex.: Prefere contato por WhatsApp; só retira à tarde',
      controller: _notesController,
      maxLines: 3,
      maxLength: customerNotesMaxLength,
      validator: validateCustomerNotes,
      onSave: (value) {
        _inputCustomer = _inputCustomer.copyWith(
          notes: normalizeCustomerNotes(value),
        );
      },
    );
  }

  Widget _buildResponsivePair(Widget left, Widget right) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _twoColumnBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.lg,
            children: [left, right],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.lg,
          children: [
            Expanded(child: left),
            Expanded(child: right),
          ],
        );
      },
    );
  }

  Widget _buildCompactSection({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Material(
      color: WsColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WsRadius.md),
        side: const BorderSide(color: WsColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              spacing: 12,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: WsColors.primaryTint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 20, color: WsColors.primary),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 1,
                    children: [
                      Text(
                        title,
                        style: WsTextStyles.titleSm.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: WsTextStyles.bodySm.copyWith(
                          color: WsColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: WsColors.border),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }

  Widget _buildCompact(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Preencha os dados de identificação e canais de contato do cliente.',
            style: WsTextStyles.bodyMd.copyWith(color: WsColors.textSecondary),
          ),
          const SizedBox(height: 20),
          _buildCompactSection(
            icon: Symbols.person,
            title: 'Identificação',
            subtitle: 'Nome completo, CPF/CNPJ e sexo do cliente',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                _buildNameField(),
                _buildCpfField(),
                _buildGenderField(),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildCompactSection(
            icon: Symbols.call,
            title: 'Contato e telefones',
            subtitle:
                'E-mail, telefone principal e até 3 telefones secundários',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                _buildEmailField(),
                _buildMainPhoneField(),
                _buildSecondaryPhones(),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildCompactSection(
            icon: Symbols.sticky_note_2,
            title: 'Observação',
            subtitle: 'Nota interna do cliente, compartilhada com as OS dele',
            child: _buildNotesField(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) return _buildCompact(context);
    return Form(
      key: _formKey,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.xl,
            children: [
              const WsPageHeader(
                title: 'Cadastro de Cliente',
                subtitle:
                    'Preencha os dados de identificação e canais de contato do cliente.',
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 20,
                children: [
                  WsSectionCard(
                    icon: Symbols.person,
                    title: 'Identificação',
                    subtitle: 'Nome completo, CPF/CNPJ e sexo do cliente',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: WsSpacing.lg,
                      children: [
                        _buildNameField(),
                        _buildResponsivePair(
                          _buildCpfField(),
                          _buildGenderField(),
                        ),
                      ],
                    ),
                  ),
                  WsSectionCard(
                    icon: Symbols.call,
                    title: 'Contato e telefones',
                    subtitle:
                        'E-mail, telefone principal e até 3 telefones secundários',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: WsSpacing.lg,
                      children: [
                        _buildResponsivePair(
                          _buildEmailField(),
                          _buildMainPhoneField(),
                        ),
                        _buildSecondaryPhones(),
                      ],
                    ),
                  ),
                  WsSectionCard(
                    icon: Symbols.sticky_note_2,
                    title: 'Observação',
                    subtitle:
                        'Nota interna do cliente, compartilhada com as OS dele',
                    child: _buildNotesField(),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: WsSpacing.xs),
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: WsSpacing.md,
                      runSpacing: WsSpacing.sm,
                      children: [
                        Semantics(
                          identifier: 'customerRegister.clear',
                          button: true,
                          child: OutlinedButton.icon(
                            onPressed: _clear,
                            icon: const Icon(
                              Symbols.refresh,
                              size: 18,
                              color: WsColors.textMuted,
                            ),
                            label: const Text('Limpar'),
                          ),
                        ),
                        Selector<CustomerRegisterController, bool>(
                          selector: (context, controller) =>
                              controller.isCreatingCustomer,
                          builder: (context, isCreatingCustomer, _) {
                            return Semantics(
                              identifier: 'customerRegister.submit',
                              button: true,
                              child: FilledButton.icon(
                                onPressed: isCreatingCustomer
                                    ? null
                                    : () => onSave(context),
                                icon: isCreatingCustomer
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: WsColors.onPrimary,
                                        ),
                                      )
                                    : const Icon(Symbols.person_add, size: 18),
                                label: Text(
                                  isCreatingCustomer
                                      ? 'Cadastrando...'
                                      : 'Cadastrar cliente',
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
