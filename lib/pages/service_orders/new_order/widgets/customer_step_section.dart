import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/cpf_cnpj_formatter.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/phone_number_formatter.dart';
import 'package:flutter_workshop_front/core/validators/cnpj_validator.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/customer/input_customer.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_form_guard.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/core/search/order_search_token.dart';
import 'package:flutter_workshop_front/utils/customer_gender_util.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';
import 'package:flutter_workshop_front/widgets/shared/secondary_phones_widget.dart';
import 'package:flutter_workshop_front/widgets/ws_search_bar_widget.dart';

class CustomerStepSection extends StatefulWidget {
  final List<NewOrderLookupMatch> matches;
  final ValueChanged<String> onQueryChanged;
  final NewOrderCustomer? selectedCustomer;
  final bool isQuickRegister;
  final void Function(
    NewOrderCustomer customer, {
    NewOrderDevice? matchedDevice,
  })
  onSelectCustomer;
  final void Function(bool quickRegister) onToggleQuickRegister;
  final void Function(NewOrderCustomer createdCustomer) onCreateQuickCustomer;

  /// Recebe o detector de digitação do cadastro rápido (ver [NewOrderFormGuard]).
  final NewOrderFormGuard? formGuard;

  /// Chave da busca, para a página rolar até ela com o teclado aberto.
  final GlobalKey? searchKey;
  final ValueChanged<bool>? onSearchFocusChanged;

  const CustomerStepSection({
    super.key,
    required this.matches,
    required this.onQueryChanged,
    required this.selectedCustomer,
    required this.isQuickRegister,
    required this.onSelectCustomer,
    required this.onToggleQuickRegister,
    required this.onCreateQuickCustomer,
    this.formGuard,
    this.searchKey,
    this.onSearchFocusChanged,
  });

  @override
  State<CustomerStepSection> createState() => _CustomerStepSectionState();
}

class _CustomerStepSectionState extends State<CustomerStepSection> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _documentController = TextEditingController();
  final _notesController = TextEditingController();
  final List<({String name, String number})> _secondaryPhones = [];
  // Os telefones secundários ficam num Form próprio: o save dele roda só quando
  // a página consulta, sem alterar o Form do cadastro rápido.
  final _secondaryPhonesFormKey = GlobalKey<FormState>();
  int _phonesResetCount = 0;
  String _query = '';
  late final bool Function() _hasInputFn = _hasInput;

  /// CNPJ é pessoa jurídica: o campo "Sexo" fica bloqueado e o valor não é
  /// enviado (mesmo padrão do cadastro e da Ficha, W2-F2).
  bool _documentIsCnpj = false;
  String? _selectedGender;

  @override
  void initState() {
    super.initState();
    widget.formGuard?.attach(_hasInputFn);
  }

  @override
  void dispose() {
    widget.formGuard?.detach(_hasInputFn);
    _nameController.dispose();
    _phoneController.dispose();
    _documentController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Texto em qualquer campo do cadastro rápido, mesmo com o formulário
  /// escondido. A busca não conta.
  bool _hasInput() =>
      _nameController.text.trim().isNotEmpty ||
      _phoneController.text.trim().isNotEmpty ||
      _documentController.text.trim().isNotEmpty ||
      _notesController.text.trim().isNotEmpty ||
      _selectedGender != null ||
      _secondaryPhonesHaveInput();

  /// Lê os telefones secundários pelo mesmo caminho de envio (`onSaved`) e
  /// descarta o resultado: só interessa se algum tem número ou nome.
  bool _secondaryPhonesHaveInput() {
    final form = _secondaryPhonesFormKey.currentState;
    if (form == null) return false;
    _secondaryPhones.clear();
    form.save();
    final typed = _secondaryPhones.isNotEmpty;
    _secondaryPhones.clear();
    return typed;
  }

  void _handleDocumentChanged(String value) {
    final isCnpj = CnpjValidator.isValid(value);
    if (isCnpj == _documentIsCnpj) return;
    setState(() {
      _documentIsCnpj = isCnpj;
      // Trocar para CNPJ descarta o sexo escolhido para a pessoa física.
      if (isCnpj) _selectedGender = null;
    });
  }

  void _submitQuickCustomer() {
    final fieldsValid = _formKey.currentState?.validate() ?? false;
    final phonesValid =
        _secondaryPhonesFormKey.currentState?.validate() ?? true;
    if (!fieldsValid || !phonesValid) return;
    _secondaryPhones.clear();
    _formKey.currentState?.save();
    _secondaryPhonesFormKey.currentState?.save();

    final customer = NewOrderCustomer(
      id: DateTime.now().millisecondsSinceEpoch % 10000,
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      secondaryPhones: List.unmodifiable(_secondaryPhones),
      document: _documentController.text.trim().isEmpty
          ? null
          : _documentController.text.trim(),
      gender: _documentIsCnpj ? null : _selectedGender,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );
    _nameController.clear();
    _phoneController.clear();
    _documentController.clear();
    _notesController.clear();
    _secondaryPhones.clear();
    _phonesResetCount++;
    setState(() {
      _documentIsCnpj = false;
      _selectedGender = null;
    });
    widget.onCreateQuickCustomer(customer);
  }

  (String?, Color?, Color?, Color?) _searchBadgeProps(
    ParsedOrderSearchToken token,
  ) {
    return switch (token.kind) {
      OrderSearchTokenKind.physicalDevice => (
        token.normalizedLabel,
        WsColors.primaryTint,
        WsColors.primaryBorder,
        WsColors.primaryDark,
      ),
      OrderSearchTokenKind.serviceOrder => (
        token.normalizedLabel,
        Colors.teal.shade50,
        Colors.teal.shade200,
        Colors.teal.shade900,
      ),
      _ => (null, null, null, null),
    };
  }

  @override
  Widget build(BuildContext context) {
    final parsedToken = ParsedOrderSearchToken.parse(_query);
    final (badgeLabel, badgeBg, badgeBorder, badgeText) = _searchBadgeProps(
      parsedToken,
    );
    final matches = widget.matches;

    return WsCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 520;
              const titleRow = Row(
                spacing: 8,
                children: [
                  Icon(Icons.person_outline, color: WsColors.primaryDark),
                  Expanded(
                    child: Text(
                      'Passo 1 — Selecionar ou Cadastrar Cliente',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              );
              final toggleBtn = Semantics(
                identifier: 'newOrder.toggleQuickCustomer',
                child: OutlinedButton.icon(
                  onPressed: () =>
                      widget.onToggleQuickRegister(!widget.isQuickRegister),
                  icon: Icon(
                    widget.isQuickRegister
                        ? Icons.people_outline
                        : Icons.person_add_alt_1_outlined,
                    size: 18,
                  ),
                  label: Text(
                    widget.isQuickRegister
                        ? 'Selecionar existente'
                        : 'Novo cliente',
                  ),
                ),
              );

              if (isCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [titleRow, toggleBtn],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(child: titleRow),
                  toggleBtn,
                ],
              );
            },
          ),
          if (!widget.isQuickRegister) ...[
            WsSearchBarWidget(
              semanticsIdentifier: 'newOrder.customerSearch',
              labelText:
                  'Buscar por cliente (nome, telefone, CPF/CNPJ), aparelho (AP-XXXX) ou OS (OS-XXXX)',
              debounceTime: 120,
              key: widget.searchKey,
              onFocusChanged: widget.onSearchFocusChanged,
              badgeLabel: badgeLabel,
              badgeBackgroundColor: badgeBg ?? WsColors.primaryTint,
              badgeBorderColor: badgeBorder ?? WsColors.primaryBorder,
              badgeTextColor: badgeText ?? WsColors.primaryDark,
              onChanged: (value) {
                setState(() => _query = value);
                widget.onQueryChanged(value);
              },
              onClear: () {
                setState(() => _query = '');
                widget.onQueryChanged('');
              },
            ),
            Column(
              spacing: 10,
              children: matches
                  .map(
                    (match) => _CustomerOptionCard(
                      // A key força a recriação do nó de semântica quando os
                      // resultados mudam, evitando reutilizar o identifier do
                      // cliente anterior.
                      key: ValueKey(match.customer.id),
                      match: match,
                      isSelected:
                          widget.selectedCustomer?.id == match.customer.id,
                      onTap: () => widget.onSelectCustomer(
                        match.customer,
                        matchedDevice: match.matchedDevice,
                      ),
                    ),
                  )
                  .toList(),
            ),
            if (matches.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Nenhum cliente, aparelho ou OS encontrado para "$_query". Use "Novo cliente" para cadastrar.',
                  style: const TextStyle(
                    color: WsColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
          ] else ...[
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  CustomTextField(
                    semanticsIdentifier: 'newOrder.quickCustomerName',
                    controller: _nameController,
                    headerLabel: 'Nome completo / Razão social *',
                    hintText: 'Ex: João Pedro Almeida',
                    icon: Icons.person_outline,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Informe o nome do cliente'
                        : null,
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 520;
                      final phoneField = CustomTextField(
                        semanticsIdentifier: 'newOrder.quickCustomerPhone',
                        controller: _phoneController,
                        headerLabel: 'Telefone principal / WhatsApp *',
                        hintText: '(11) 99999-9999',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [PhoneNumberFormatter()],
                        validator: FormValidators.mainPhone,
                      );
                      final docField = CustomTextField(
                        semanticsIdentifier: 'newOrder.quickCustomerDoc',
                        controller: _documentController,
                        headerLabel: 'CPF / CNPJ *',
                        hintText: '000.000.000-00 ou 00.000.000/0000-00',
                        icon: Icons.badge_outlined,
                        inputFormatters: [CpfCnpjFormatter()],
                        keyboardType: TextInputType.text,
                        onChanged: _handleDocumentChanged,
                        validator: FormValidators.cpfCnpj,
                      );
                      // O `POST /v1/customer` exige o sexo para CPF, por isso
                      // o cadastro rápido pede o campo como o cadastro completo.
                      final genderDropdown = WsDropdownFormField<String>(
                        key: ValueKey(
                          'newOrder.quickCustomerGender.$_documentIsCnpj',
                        ),
                        semanticsIdentifier: 'newOrder.quickCustomerGender',
                        value: _selectedGender,
                        headerLabel: _documentIsCnpj ? 'Sexo' : 'Sexo *',
                        hintText: _documentIsCnpj
                            ? 'Não se aplica a CNPJ'
                            : 'Selecione',
                        enabled: !_documentIsCnpj,
                        items: [
                          for (final gender in customerGenderItems)
                            WsDropdownOption(value: gender, label: gender),
                        ],
                        validator: _documentIsCnpj
                            ? null
                            : FormValidators.required(
                                'Por favor, selecione o sexo',
                              ),
                        onChanged: (value) =>
                            setState(() => _selectedGender = value),
                      );
                      final genderField = _documentIsCnpj
                          ? Tooltip(
                              message:
                                  'CNPJ identifica pessoa jurídica, que não '
                                  'possui sexo. O campo fica desabilitado.',
                              waitDuration: const Duration(milliseconds: 300),
                              child: genderDropdown,
                            )
                          : genderDropdown;

                      if (isCompact) {
                        return Column(
                          spacing: 14,
                          children: [phoneField, docField, genderField],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 14,
                        children: [
                          Expanded(child: phoneField),
                          Expanded(child: docField),
                          Expanded(child: genderField),
                        ],
                      );
                    },
                  ),
                  const Divider(height: 8, color: WsColors.border),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      const Text(
                        'Telefones secundários (opcional, até 3)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: WsColors.textPrimary,
                        ),
                      ),
                      Form(
                        key: _secondaryPhonesFormKey,
                        child: SecondaryPhonesWidget(
                          key: ValueKey(
                            'new_order_secondary_phones_$_phonesResetCount',
                          ),
                          isEditing: true,
                          onSaved: (value) {
                            if (value == null) return;
                            final number = (value.number ?? '').trim();
                            final name = (value.name ?? '').trim();
                            if (number.isNotEmpty || name.isNotEmpty) {
                              _secondaryPhones.add((
                                name: name,
                                number: number,
                              ));
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  CustomTextField(
                    semanticsIdentifier: 'newOrder.quickCustomerNotes',
                    controller: _notesController,
                    headerLabel: 'Observação do cliente (opcional)',
                    hintText: 'Ex: Prefere contato via WhatsApp',
                    maxLines: 3,
                    maxLength: customerNotesMaxLength,
                    validator: validateCustomerNotes,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Semantics(
                      identifier: 'newOrder.quickCustomerSubmit',
                      child: FilledButton.icon(
                        onPressed: _submitQuickCustomer,
                        icon: const Icon(Icons.arrow_forward, size: 18),
                        label: const Text('Salvar cliente e avançar'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CustomerOptionCard extends StatelessWidget {
  final NewOrderLookupMatch match;
  final bool isSelected;
  final VoidCallback onTap;

  const _CustomerOptionCard({
    super.key,
    required this.match,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final customer = match.customer;
    final matchedDevice = match.matchedDevice;
    final devicesCount = match.devicesCount;

    return Semantics(
      identifier: 'newOrder.customerCard.${customer.id}',
      child: HoverableCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        color: isSelected ? WsColors.primaryTint.withAlpha(90) : Colors.white,
        borderSide: BorderSide(
          color: isSelected ? WsColors.primary : WsColors.border,
          width: isSelected ? 1.5 : 1,
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: isSelected
                  ? WsColors.primary
                  : WsColors.primaryTint,
              foregroundColor: isSelected ? Colors.white : WsColors.primary,
              child: Text(customer.name.substring(0, 1).toUpperCase()),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    customer.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        customer.phone,
                        style: const TextStyle(
                          fontSize: 13,
                          color: WsColors.textSecondary,
                        ),
                      ),
                      if (customer.secondaryPhones.isNotEmpty)
                        Text(
                          '+${customer.secondaryPhones.length} telefone${customer.secondaryPhones.length == 1 ? '' : 's'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: WsColors.primaryDark,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      if (customer.document != null)
                        Text(
                          customer.document!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: WsColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  if (customer.notes?.trim().isNotEmpty ?? false)
                    Text(
                      'Obs.: ${customer.notes!.trim()}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: WsColors.textSecondary,
                      ),
                    ),
                  if (matchedDevice != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (match.matchedOrderId != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.teal.shade50,
                                borderRadius: BorderRadius.circular(
                                  WsRadius.pill,
                                ),
                                border: Border.all(color: Colors.teal.shade200),
                              ),
                              child: Text(
                                'OS-${match.matchedOrderId.toString().padLeft(4, '0')}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.teal.shade900,
                                ),
                              ),
                            ),
                          WsDeviceCodeBadge(code: matchedDevice.apCode),
                          Text(
                            matchedDevice.typeBrandModel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: WsColors.primaryDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 6,
              children: [
                if (devicesCount != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: WsColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$devicesCount aparelho${devicesCount == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                const Icon(Icons.chevron_right, color: Colors.black54),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
