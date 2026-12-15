import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/debouncer.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/search/order_search_token.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/cpf_cnpj_formatter.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/phone_number_formatter.dart';
import 'package:flutter_workshop_front/core/validators/cnpj_validator.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/customer/input_customer.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_form_guard.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';
import 'package:flutter_workshop_front/utils/customer_gender_util.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/shared/secondary_phones_widget.dart';
import 'package:material_symbols_icons/symbols.dart';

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
  void didUpdateWidget(covariant CustomerStepSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Ao escolher um cliente existente com o cadastro rápido preenchido, o
    // rascunho do formulário não deve seguir escondido para os próximos passos.
    final selectedChanged =
        oldWidget.selectedCustomer?.id != widget.selectedCustomer?.id;
    if (selectedChanged && widget.selectedCustomer != null && _hasInput()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _clearQuickForm();
      });
    }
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

  void _clearQuickForm() {
    _formKey.currentState?.reset();
    _secondaryPhonesFormKey.currentState?.reset();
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
    _clearQuickForm();
    widget.onCreateQuickCustomer(customer);
  }

  (String?, Color, Color, Color) _searchBadgeProps(
    ParsedOrderSearchToken token,
  ) {
    return switch (token.kind) {
      OrderSearchTokenKind.physicalDevice => (
        token.normalizedLabel,
        WsColors.primaryTint,
        WsColors.primaryBorder,
        WsColors.primaryDeep,
      ),
      OrderSearchTokenKind.serviceOrder => (
        token.normalizedLabel,
        WsColors.infoTint,
        WsColors.info.withValues(alpha: 0.25),
        WsColors.info,
      ),
      _ => (
        null,
        WsColors.primaryTint,
        WsColors.primaryBorder,
        WsColors.primaryDeep,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final parsedToken = ParsedOrderSearchToken.parse(_query);
    final (badgeLabel, badgeBg, badgeBorder, badgeText) = _searchBadgeProps(
      parsedToken,
    );
    final matches = widget.matches;
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 800;
    final isNarrow = isMobile || width < 640;

    final sectionSpacing = isNarrow ? 14.0 : 20.0;
    return WsCard(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = isMobile || constraints.maxWidth < 560;
              final texts = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    'Selecionar ou cadastrar cliente',
                    style: WsTextStyles.headlineMd.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Pesquise pelo nome, telefone, CPF/CNPJ, aparelho ou código de OS anterior.',
                    style: WsTextStyles.bodySm.copyWith(
                      color: WsColors.textSecondary,
                    ),
                  ),
                ],
              );
              final newCustomerButton = Semantics(
                identifier: 'newOrder.toggleQuickCustomer',
                button: true,
                child: FilledButton.icon(
                  onPressed: () =>
                      widget.onToggleQuickRegister(!widget.isQuickRegister),
                  style: isMobile
                      ? FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          textStyle: WsTextStyles.bodyMd.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          iconSize: 18,
                        )
                      : null,
                  icon: const Icon(Symbols.person_add, size: 18),
                  label: const Text('Novo cliente'),
                ),
              );
              if (isCompact) {
                return Column(
                  crossAxisAlignment: isMobile
                      ? CrossAxisAlignment.stretch
                      : CrossAxisAlignment.start,
                  spacing: 12,
                  children: [texts, newCustomerButton],
                );
              }
              return Row(
                spacing: 16,
                children: [
                  Expanded(child: texts),
                  newCustomerButton,
                ],
              );
            },
          ),
          SizedBox(height: sectionSpacing),
          Visibility(
            visible: widget.isQuickRegister,
            maintainState: true,
            maintainAnimation: false,
            maintainSize: false,
            child: Padding(
              padding: EdgeInsets.only(bottom: sectionSpacing),
              child: Container(
                decoration: BoxDecoration(
                  color: WsColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(WsRadius.md),
                  border: Border.all(color: WsColors.border),
                ),
                padding: EdgeInsets.all(isMobile ? 14 : 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: isMobile ? 14 : 16,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Cadastro rápido de cliente',
                              style: WsTextStyles.titleSm.copyWith(
                                color: WsColors.textPrimary,
                              ),
                            ),
                          ),
                          Semantics(
                            identifier: 'newOrder.quickCustomerCancel',
                            button: true,
                            child: TextButton(
                              onPressed: () =>
                                  widget.onToggleQuickRegister(false),
                              style: TextButton.styleFrom(
                                foregroundColor: WsColors.textSecondary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: WsTextStyles.bodySm.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                              ).touchSafe(context),
                              child: const Text('Cancelar'),
                            ),
                          ),
                        ],
                      ),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isCompact =
                              isMobile || constraints.maxWidth < 620;
                          final nameField = CustomTextField(
                            semanticsIdentifier: 'newOrder.quickCustomerName',
                            controller: _nameController,
                            headerLabel: 'Nome completo / Razão social *',
                            hintText: 'Ex.: Mariana Souza Lima',
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Informe o nome do cliente'
                                : null,
                          );
                          final phoneField = CustomTextField(
                            semanticsIdentifier: 'newOrder.quickCustomerPhone',
                            controller: _phoneController,
                            headerLabel: 'Telefone principal / WhatsApp *',
                            hintText: '(11) 99999-0000',
                            keyboardType: TextInputType.phone,
                            inputFormatters: [PhoneNumberFormatter()],
                            validator: FormValidators.mainPhone,
                          );
                          final docField = CustomTextField(
                            semanticsIdentifier: 'newOrder.quickCustomerDoc',
                            controller: _documentController,
                            headerLabel: 'CPF / CNPJ *',
                            hintText: '000.000.000-00 ou 00.000.000/0000-00',
                            inputFormatters: [CpfCnpjFormatter()],
                            keyboardType: TextInputType.text,
                            onChanged: _handleDocumentChanged,
                            validator: FormValidators.cpfCnpj,
                          );
                          final genderDropdown = WsDropdownFormField<String>(
                            key: ValueKey(
                              'newOrder.quickCustomerGender.$_documentIsCnpj',
                            ),
                            semanticsIdentifier: 'newOrder.quickCustomerGender',
                            value: _selectedGender,
                            headerLabel: _documentIsCnpj ? 'Sexo' : 'Sexo *',
                            hintText: _documentIsCnpj
                                ? 'Não se aplica a CNPJ'
                                : 'Selecionar...',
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
                                  waitDuration: const Duration(
                                    milliseconds: 300,
                                  ),
                                  child: genderDropdown,
                                )
                              : genderDropdown;

                          if (isCompact) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 14,
                              children: [
                                nameField,
                                phoneField,
                                docField,
                                genderField,
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 14,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 14,
                                children: [
                                  Expanded(flex: 2, child: nameField),
                                  Expanded(child: phoneField),
                                ],
                              ),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 14,
                                children: [
                                  Expanded(child: docField),
                                  Expanded(child: genderField),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Text(
                            'Telefones secundários (opcional, até 3)',
                            style: WsTextStyles.bodySm.copyWith(
                              fontWeight: FontWeight.w500,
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
                        maxLines: 1,
                        maxLength: customerNotesMaxLength,
                        validator: validateCustomerNotes,
                      ),
                      Builder(
                        builder: (context) {
                          final submitButton = Semantics(
                            identifier: 'newOrder.quickCustomerSubmit',
                            button: true,
                            child: FilledButton(
                              onPressed: _submitQuickCustomer,
                              style: isMobile
                                  ? FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(44),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      textStyle: WsTextStyles.bodyMd.copyWith(
                                        fontWeight: FontWeight.w500,
                                      ),
                                      iconSize: 18,
                                    )
                                  : null,
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 8,
                                children: [
                                  Flexible(
                                    child: Text('Salvar cliente e avançar'),
                                  ),
                                  Icon(Symbols.arrow_forward, size: 18),
                                ],
                              ),
                            ),
                          );
                          if (isMobile) return submitButton;
                          return Align(
                            alignment: Alignment.centerRight,
                            child: submitButton,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _CustomerSearchField(
            key: widget.searchKey,
            initialQuery: _query,
            badgeLabel: badgeLabel,
            badgeBackgroundColor: badgeBg,
            badgeBorderColor: badgeBorder,
            badgeTextColor: badgeText,
            onFocusChanged: widget.onSearchFocusChanged,
            onChanged: (value) {
              setState(() => _query = value);
              widget.onQueryChanged(value);
            },
            onClear: () {
              setState(() => _query = '');
              widget.onQueryChanged('');
            },
          ),
          SizedBox(height: sectionSpacing),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (isMobile)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'Clientes recentes e resultados · ',
                        ),
                        TextSpan(
                          text:
                              '${matches.length} '
                              'encontrado${matches.length == 1 ? '' : 's'}',
                          style: const TextStyle(
                            color: WsColors.textPrimary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    style: WsTextStyles.labelMd.copyWith(
                      fontWeight: FontWeight.w500,
                      color: WsColors.textMuted,
                    ),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          'CLIENTES RECENTES E RESULTADOS',
                          style: WsTextStyles.labelMd.copyWith(
                            letterSpacing: 0.4,
                            color: WsColors.textMuted,
                          ),
                        ),
                      ),
                      Text(
                        '${matches.length} '
                        'encontrado${matches.length == 1 ? '' : 's'}',
                        style: WsTextStyles.bodySm.copyWith(
                          color: WsColors.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              if (matches.isNotEmpty)
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: WsColors.surface,
                    borderRadius: BorderRadius.circular(WsRadius.md),
                    border: Border.all(color: WsColors.border),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < matches.length; i++) ...[
                        if (i > 0)
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: WsColors.border,
                          ),
                        _CustomerOptionCard(
                          // A key força a recriação do nó de semântica quando os
                          // resultados mudam, evitando reutilizar o identifier do
                          // cliente anterior.
                          key: ValueKey(matches[i].customer.id),
                          match: matches[i],
                          isSelected:
                              widget.selectedCustomer?.id ==
                              matches[i].customer.id,
                          onTap: () => widget.onSelectCustomer(
                            matches[i].customer,
                            matchedDevice: matches[i].matchedDevice,
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              else if (_query.trim().isNotEmpty)
                if (isMobile)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: WsColors.surfaceContainerLow.withValues(
                        alpha: 0.5,
                      ),
                      borderRadius: BorderRadius.circular(WsRadius.md),
                      border: Border.all(color: WsColors.borderStrong),
                    ),
                    child: Text(
                      'Nenhum cliente, aparelho ou OS encontrado para "$_query". Use "Novo cliente" para cadastrar.',
                      textAlign: TextAlign.center,
                      style: WsTextStyles.bodySm.copyWith(
                        color: WsColors.textSecondary,
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Nenhum cliente, aparelho ou OS encontrado para "$_query". Use "Novo cliente" para cadastrar.',
                      style: WsTextStyles.bodySm.copyWith(
                        color: WsColors.textSecondary,
                      ),
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CustomerSearchField extends StatefulWidget {
  final String initialQuery;
  final String? badgeLabel;
  final Color badgeBackgroundColor;
  final Color badgeBorderColor;
  final Color badgeTextColor;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final ValueChanged<bool>? onFocusChanged;

  const _CustomerSearchField({
    super.key,
    required this.initialQuery,
    required this.badgeLabel,
    required this.badgeBackgroundColor,
    required this.badgeBorderColor,
    required this.badgeTextColor,
    required this.onChanged,
    required this.onClear,
    this.onFocusChanged,
  });

  @override
  State<_CustomerSearchField> createState() => _CustomerSearchFieldState();
}

class _CustomerSearchFieldState extends State<_CustomerSearchField> {
  static const _debounceMs = 120;

  late final TextEditingController _controller = TextEditingController(
    text: widget.initialQuery,
  );
  final FocusNode _focusNode = FocusNode();
  late final Debouncer _debouncer = Debouncer(milliseconds: _debounceMs);

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChanged);
  }

  void _handleFocusChanged() {
    if (mounted) setState(() {});
    widget.onFocusChanged?.call(_focusNode.hasFocus);
  }

  @override
  void dispose() {
    _debouncer.cancel();
    _focusNode.removeListener(_handleFocusChanged);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleChanged(String value) {
    setState(() {});
    _debouncer.run(() => widget.onChanged(value));
  }

  void _handleClear() {
    _debouncer.cancel();
    _controller.clear();
    setState(() {});
    widget.onClear();
  }

  @override
  Widget build(BuildContext context) {
    final hasFocus = _focusNode.hasFocus;
    final hasText = _controller.text.isNotEmpty;
    final badge = widget.badgeLabel;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: hasFocus ? WsColors.surface : WsColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(
          color: hasFocus ? WsColors.primary : WsColors.border,
          width: hasFocus ? 1.5 : 1,
        ),
      ),
      padding: const EdgeInsets.only(left: 14, right: 4),
      child: Row(
        spacing: 8,
        children: [
          const Icon(Symbols.search, size: 20, color: WsColors.textMuted),
          Expanded(
            child: Semantics(
              identifier: 'newOrder.customerSearch',
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                style: WsTextStyles.bodyMd.copyWith(
                  color: WsColors.textPrimary,
                ),
                onChanged: _handleChanged,
                decoration: InputDecoration(
                  hintText:
                      'Buscar por cliente (nome, telefone, CPF/CNPJ), aparelho (AP-XXXX) ou OS (OS-XXXX)',
                  hintStyle: WsTextStyles.bodyMd.copyWith(
                    color: WsColors.textMuted,
                  ),
                  filled: false,
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
          if (badge != null && badge.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: widget.badgeBackgroundColor,
                borderRadius: BorderRadius.circular(WsRadius.pill),
                border: Border.all(color: widget.badgeBorderColor),
              ),
              child: Text(
                badge,
                style: WsTextStyles.labelMd.copyWith(
                  fontFamily: WsFonts.mono,
                  color: widget.badgeTextColor,
                ),
              ),
            ),
          if (hasText)
            Semantics(
              identifier: 'newOrder.customerSearch.clear',
              button: true,
              child: IconButton(
                onPressed: _handleClear,
                tooltip: 'Limpar busca',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Symbols.close,
                  size: 18,
                  color: WsColors.textMuted,
                ),
              ),
            )
          else
            const SizedBox(width: 8),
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

  static String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.substring(0, 1);
    final second = parts.length > 1
        ? parts[1].substring(0, 1)
        : (parts.first.length > 1 ? parts.first.substring(1, 2) : '');
    return '$first$second'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final customer = match.customer;
    final matchedDevice = match.matchedDevice;
    final devicesCount = match.devicesCount;
    final document = customer.document?.trim() ?? '';
    final notes = customer.notes?.trim() ?? '';
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 800;

    Wrap buildMeta({required bool includeDevicesCount}) {
      final meta = <Widget>[];
      void addSeparator() {
        if (meta.isEmpty) return;
        meta.add(
          Text(
            '•',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
          ),
        );
      }

      meta.add(
        Text(
          BrFormat.phone(customer.phone),
          style: WsTextStyles.bodySm.copyWith(
            fontFamily: WsFonts.mono,
            color: WsColors.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
      if (document.isNotEmpty) {
        addSeparator();
        meta.add(
          Text(
            BrFormat.document(document),
            style: WsTextStyles.bodySm.copyWith(
              fontFamily: WsFonts.mono,
              color: WsColors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        );
      }
      if (includeDevicesCount && devicesCount != null) {
        addSeparator();
        meta.add(
          Text(
            '$devicesCount '
            'aparelho${devicesCount == 1 ? '' : 's'} '
            'cadastrado${devicesCount == 1 ? '' : 's'}',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
          ),
        );
      }
      return Wrap(
        spacing: 8,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: meta,
      );
    }

    final notesWidget = notes.isNotEmpty
        ? Text(
            'Obs.: $notes',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          )
        : null;

    final matchedDeviceWidget = matchedDevice == null
        ? null
        : Padding(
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
                      color: WsColors.infoTint,
                      borderRadius: BorderRadius.circular(WsRadius.pill),
                      border: Border.all(
                        color: WsColors.info.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      newOrderOrderCode(match.matchedOrderId!),
                      style: WsTextStyles.labelMd.copyWith(
                        fontFamily: WsFonts.mono,
                        color: WsColors.info,
                      ),
                    ),
                  ),
                WsDeviceCodeBadge(code: matchedDevice.apCode),
                Text(
                  matchedDevice.typeBrandModel,
                  style: WsTextStyles.bodySm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: WsColors.primaryDeep,
                  ),
                ),
              ],
            ),
          );

    final nameWidget = Text(
      customer.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
    );

    return Semantics(
      identifier: 'newOrder.customerCard.${customer.id}',
      button: true,
      child: Material(
        color: WsColors.surface,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onTap,
          hoverColor: WsColors.surfaceHover,
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: isMobile
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            nameWidget,
                            buildMeta(includeDevicesCount: false),
                            if (devicesCount != null)
                              Text(
                                '$devicesCount '
                                'aparelho${devicesCount == 1 ? '' : 's'} '
                                'cadastrado${devicesCount == 1 ? '' : 's'}',
                                style: WsTextStyles.labelMd.copyWith(
                                  fontWeight: FontWeight.w400,
                                  color: WsColors.textMuted,
                                ),
                              ),
                            ?notesWidget,
                            ?matchedDeviceWidget,
                          ],
                        ),
                      ),
                      const Icon(
                        Symbols.chevron_right,
                        size: 20,
                        color: WsColors.textMuted,
                      ),
                    ],
                  ),
                )
              : Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: width < 640 ? 10 : 14,
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? WsColors.primary
                              : WsColors.primaryTint,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          _initials(customer.name),
                          style: WsTextStyles.titleSm.copyWith(
                            color: isSelected
                                ? WsColors.onPrimary
                                : WsColors.primary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            nameWidget,
                            buildMeta(includeDevicesCount: true),
                            ?notesWidget,
                            ?matchedDeviceWidget,
                          ],
                        ),
                      ),
                      const Icon(
                        Symbols.chevron_right,
                        size: 20,
                        color: WsColors.textMuted,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
