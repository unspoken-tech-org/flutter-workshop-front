import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/cpf_cnpj_formatter.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/phone_number_formatter.dart';
import 'package:flutter_workshop_front/core/validators/cnpj_validator.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/core/whatsapp/whatsapp_link.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/models/customer/input_customer.dart';
import 'package:flutter_workshop_front/utils/customer_gender_util.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_header_row.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_dropdown_button_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_action_button.dart';

class _SecondaryPhoneControllers {
  final int? id;
  final TextEditingController nameController;
  final TextEditingController numberController;

  _SecondaryPhoneControllers({this.id, String name = '', String number = ''})
    : nameController = TextEditingController(text: name),
      numberController = TextEditingController(text: number);

  void dispose() {
    nameController.dispose();
    numberController.dispose();
  }
}

class CustomerHeaderCard extends StatefulWidget {
  final CustomerModel customer;
  final int physicalDeviceCount;
  final int totalOrdersCount;
  final bool isSaving;
  final Future<bool> Function(InputCustomer input) onSaveCustomer;

  const CustomerHeaderCard({
    super.key,
    required this.customer,
    required this.physicalDeviceCount,
    required this.totalOrdersCount,
    this.isSaving = false,
    required this.onSaveCustomer,
  });

  @override
  State<CustomerHeaderCard> createState() => _CustomerHeaderCardState();
}

class _CustomerHeaderCardState extends State<CustomerHeaderCard> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isEditing = false;

  late TextEditingController _nameController;
  late TextEditingController _cpfController;
  late TextEditingController _emailController;
  late TextEditingController _mainPhoneController;
  late TextEditingController _notesController;
  late List<_SecondaryPhoneControllers> _secondaryPhoneControllers;

  /// CNPJ é pessoa jurídica: o campo "Sexo" some da edição e não é enviado.
  bool _documentIsCnpj = false;
  String? _selectedGender;

  PhoneModel? get _mainPhone {
    for (final p in widget.customer.phones) {
      if (p.main) return p;
    }
    return widget.customer.phones.isNotEmpty
        ? widget.customer.phones.first
        : null;
  }

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  @override
  void didUpdateWidget(covariant CustomerHeaderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.customer != widget.customer && !_isEditing) {
      _disposeControllers();
      _initControllers();
    }
  }

  void _initControllers() {
    _nameController = TextEditingController(text: widget.customer.name);
    _cpfController = TextEditingController(
      text: BrFormat.document(widget.customer.cpf),
    );
    _emailController = TextEditingController(text: widget.customer.email ?? '');
    _notesController = TextEditingController(text: widget.customer.notes ?? '');
    final mainPhone = _mainPhone;
    _mainPhoneController = TextEditingController(
      text: mainPhone != null ? BrFormat.phone(mainPhone.number) : '',
    );
    _secondaryPhoneControllers = widget.customer.phones
        .where((p) => !p.main)
        .map(
          (p) => _SecondaryPhoneControllers(
            id: p.idCellphone,
            name: p.name ?? '',
            number: BrFormat.phone(p.number),
          ),
        )
        .toList();
    _documentIsCnpj = CnpjValidator.isValid(widget.customer.cpf);
    _selectedGender = customerGenderLabel(widget.customer.gender);
  }

  void _disposeControllers() {
    _nameController.dispose();
    _cpfController.dispose();
    _emailController.dispose();
    _mainPhoneController.dispose();
    _notesController.dispose();
    for (final entry in _secondaryPhoneControllers) {
      entry.dispose();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _startEditing() {
    _disposeControllers();
    _initControllers();
    setState(() => _isEditing = true);
  }

  void _cancelEditing() {
    _disposeControllers();
    _initControllers();
    setState(() => _isEditing = false);
  }

  void _addSecondaryPhone() {
    setState(() {
      _secondaryPhoneControllers.add(_SecondaryPhoneControllers());
    });
  }

  void _removeSecondaryPhone(int index) {
    setState(() {
      final removed = _secondaryPhoneControllers.removeAt(index);
      removed.dispose();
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

  Future<void> _saveEditing() async {
    if (widget.isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final mainPhone = _mainPhone;
    final updatedPhones = <InputCustomerPhone>[
      InputCustomerPhone(
        id: mainPhone?.idCellphone,
        name: mainPhone?.name ?? 'Principal',
        number: BrFormat.digitsOnly(_mainPhoneController.text),
        isPrimary: true,
      ),
      ..._secondaryPhoneControllers.map(
        (entry) => InputCustomerPhone(
          id: entry.id,
          name: entry.nameController.text.trim().isEmpty
              ? 'Secundário'
              : entry.nameController.text.trim(),
          number: BrFormat.digitsOnly(entry.numberController.text),
          isPrimary: false,
        ),
      ),
    ];

    final email = _emailController.text.trim();
    final input = InputCustomer(
      name: _nameController.text.trim(),
      cpf: BrFormat.normalizeDocument(_cpfController.text),
      email: email.isEmpty ? null : email,
      gender: _documentIsCnpj ? null : _selectedGender,
      notes: normalizeCustomerNotes(_notesController.text),
      phones: updatedPhones,
    );

    final ok = await widget.onSaveCustomer(input);
    if (!mounted) return;
    if (ok) {
      setState(() => _isEditing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final actions = _HeaderActions(
      isEditing: _isEditing,
      onEdit: _startEditing,
    );

    if (_isEditing) {
      return _HeaderShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            WsHeaderRow(
              leading: const Text('Editar cliente', style: WsTextStyles.h1),
              trailing: actions,
            ),
            _CustomerEditForm(
              formKey: _formKey,
              nameController: _nameController,
              cpfController: _cpfController,
              emailController: _emailController,
              notesController: _notesController,
              mainPhoneLabel: _mainPhone?.name ?? 'Principal',
              mainPhoneController: _mainPhoneController,
              secondaryPhoneControllers: _secondaryPhoneControllers,
              documentIsCnpj: _documentIsCnpj,
              selectedGender: _selectedGender,
              onDocumentChanged: _handleDocumentChanged,
              onGenderChanged: (value) =>
                  setState(() => _selectedGender = value),
              isSaving: widget.isSaving,
              onAddSecondaryPhone: _addSecondaryPhone,
              onRemoveSecondaryPhone: _removeSecondaryPhone,
              onCancel: _cancelEditing,
              onSave: () => unawaited(_saveEditing()),
            ),
          ],
        ),
      );
    }

    final emailText = (widget.customer.email ?? '').trim();
    final document = widget.customer.cpf.trim();
    final formattedDocument = document.isEmpty
        ? '—'
        : BrFormat.document(document);
    final documentIsCnpj = CnpjValidator.isValid(document);
    final gender = customerGenderLabel(widget.customer.gender);

    final idInfo = <_InfoSpec>[
      _InfoSpec(
        icon: Icons.badge_outlined,
        label: documentIsCnpj ? 'CNPJ' : 'CPF',
        value: formattedDocument,
        copyValue: document.isEmpty ? null : formattedDocument,
        copySemanticsIdentifier: 'customerDetail.copyDocument',
      ),
      // Q8: a linha continua visível para CNPJ, com "—", porque pessoa
      // jurídica não tem sexo e a ausência da linha parecia dado faltando.
      // Para CPF o rótulo vem normalizado do valor da API.
      _InfoSpec(
        icon: Icons.person_outline,
        label: 'Sexo',
        value: gender ?? '—',
        semanticsIdentifier: 'customerDetail.gender',
      ),
      _InfoSpec(
        icon: Icons.email_outlined,
        label: 'E-mail',
        value: emailText.isEmpty ? '—' : emailText,
      ),
    ];

    final phoneInfo = widget.customer.phones
        .map(
          (phone) => _InfoSpec(
            icon: phone.main
                ? Icons.phone_android_outlined
                : Icons.phone_outlined,
            label: (phone.name ?? '').trim().isNotEmpty
                ? phone.name!.trim()
                : (phone.main ? 'Principal' : 'Secundário'),
            value: BrFormat.phone(phone.number),
            copyValue: BrFormat.phone(phone.number),
            copySemanticsIdentifier:
                'customerDetail.copyPhone.${phone.idCellphone}',
            whatsappPhone: phone.number,
            whatsappSemanticsIdentifier:
                'customerDetail.whatsapp.${phone.idCellphone}',
          ),
        )
        .toList();
    final notes = (widget.customer.notes ?? '').trim();
    final metrics = [
      _MetricSpec(
        icon: Icons.devices_other_outlined,
        label: 'aparelhos físicos',
        value: widget.physicalDeviceCount,
      ),
      _MetricSpec(
        icon: Icons.receipt_long_outlined,
        label: 'ordens de serviço',
        value: widget.totalOrdersCount,
      ),
    ];

    // D-12: variante E · Lista de dados.
    return _DefinitionListHeader(
      name: widget.customer.name,
      idInfo: idInfo,
      phoneInfo: phoneInfo,
      notes: notes.isEmpty ? null : notes,
      metrics: metrics,
      actions: actions,
    );
  }
}

class _InfoSpec {
  final IconData icon;
  final String label;
  final String value;

  /// Quando presente, a linha ganha um botão de copiar este texto.
  final String? copyValue;
  final String? copySemanticsIdentifier;
  final String? semanticsIdentifier;

  /// Telefone da linha; quando presente, a linha ganha o atalho `wa.me`.
  final String? whatsappPhone;
  final String? whatsappSemanticsIdentifier;

  const _InfoSpec({
    required this.icon,
    required this.label,
    required this.value,
    this.copyValue,
    this.copySemanticsIdentifier,
    this.semanticsIdentifier,
    this.whatsappPhone,
    this.whatsappSemanticsIdentifier,
  });
}

class _HeaderShell extends StatelessWidget {
  final Widget child;

  const _HeaderShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.lg),
        border: Border.all(color: WsColors.border),
      ),
      child: child,
    );
  }
}

class _HeaderActions extends StatelessWidget {
  final bool isEditing;
  final VoidCallback onEdit;

  const _HeaderActions({required this.isEditing, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    if (isEditing) return const SizedBox.shrink();
    return Semantics(
      identifier: 'customerDetail.editCustomer',
      button: true,
      child: OutlinedButton.icon(
        onPressed: onEdit,
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text('Editar cliente'),
      ),
    );
  }
}

class _CustomerEditForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController cpfController;
  final TextEditingController emailController;
  final TextEditingController notesController;
  final String mainPhoneLabel;
  final TextEditingController mainPhoneController;
  final List<_SecondaryPhoneControllers> secondaryPhoneControllers;
  final bool documentIsCnpj;
  final String? selectedGender;
  final ValueChanged<String> onDocumentChanged;
  final ValueChanged<String?> onGenderChanged;
  final bool isSaving;
  final VoidCallback onAddSecondaryPhone;
  final ValueChanged<int> onRemoveSecondaryPhone;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _CustomerEditForm({
    required this.formKey,
    required this.nameController,
    required this.cpfController,
    required this.emailController,
    required this.notesController,
    required this.mainPhoneLabel,
    required this.mainPhoneController,
    required this.secondaryPhoneControllers,
    required this.documentIsCnpj,
    required this.selectedGender,
    required this.onDocumentChanged,
    required this.onGenderChanged,
    required this.isSaving,
    required this.onAddSecondaryPhone,
    required this.onRemoveSecondaryPhone,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          CustomTextField(
            semanticsIdentifier: 'customerDetail.editName',
            headerLabel: 'Nome *',
            controller: nameController,
            validator: FormValidators.name,
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 220,
                child: CustomTextField(
                  semanticsIdentifier: 'customerDetail.editCpf',
                  headerLabel: 'CPF/CNPJ *',
                  controller: cpfController,
                  inputFormatters: [CpfCnpjFormatter()],
                  onChanged: onDocumentChanged,
                  validator: FormValidators.cpfCnpj,
                ),
              ),
              SizedBox(
                width: 220,
                child: _CustomerGenderField(
                  documentIsCnpj: documentIsCnpj,
                  selectedGender: selectedGender,
                  onGenderChanged: onGenderChanged,
                ),
              ),
              SizedBox(
                width: 280,
                child: CustomTextField(
                  semanticsIdentifier: 'customerDetail.editEmail',
                  headerLabel: 'E-mail',
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: FormValidators.optionalEmail,
                ),
              ),
              SizedBox(
                width: 230,
                child: CustomTextField(
                  semanticsIdentifier: 'customerDetail.editMainPhone',
                  headerLabel: '$mainPhoneLabel *',
                  controller: mainPhoneController,
                  inputFormatters: [PhoneNumberFormatter()],
                  keyboardType: TextInputType.phone,
                  validator: FormValidators.mainPhone,
                ),
              ),
            ],
          ),
          const Divider(height: 8),
          CustomTextField(
            semanticsIdentifier: 'customerDetail.editNotes',
            headerLabel: 'Observação do cliente (opcional)',
            hintText: 'Ex.: Prefere contato por WhatsApp; só retira à tarde',
            controller: notesController,
            maxLines: 3,
            maxLength: customerNotesMaxLength,
            validator: validateCustomerNotes,
          ),
          Row(
            children: [
              const Expanded(
                child: Text('Telefones secundários', style: WsTextStyles.h5),
              ),
              Semantics(
                identifier: 'customerDetail.addSecondaryPhone',
                button: true,
                child: TextButton.icon(
                  onPressed: onAddSecondaryPhone,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Adicionar telefone'),
                ),
              ),
            ],
          ),
          if (secondaryPhoneControllers.isEmpty)
            Text(
              'Nenhum telefone secundário cadastrado.',
              style: WsTextStyles.caption.copyWith(color: Colors.black54),
            )
          else
            ...List.generate(secondaryPhoneControllers.length, (index) {
              final entry = secondaryPhoneControllers[index];
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 10,
                children: [
                  Expanded(
                    child: CustomTextField(
                      semanticsIdentifier:
                          'customerDetail.editSecondaryPhoneName.$index',
                      headerLabel: 'Nome / Rótulo',
                      hintText: 'Ex.: Almoxarifado, Recado...',
                      controller: entry.nameController,
                    ),
                  ),
                  Expanded(
                    child: CustomTextField(
                      semanticsIdentifier:
                          'customerDetail.editSecondaryPhoneNumber.$index',
                      headerLabel: 'Número *',
                      hintText: '(11) 99999-9999',
                      controller: entry.numberController,
                      inputFormatters: [PhoneNumberFormatter()],
                      keyboardType: TextInputType.phone,
                      validator: FormValidators.mainPhone,
                    ),
                  ),
                  Semantics(
                    identifier: 'customerDetail.removeSecondaryPhone.$index',
                    button: true,
                    child: IconButton(
                      tooltip: 'Remover telefone',
                      onPressed: () => onRemoveSecondaryPhone(index),
                      icon: Icon(
                        Icons.delete_outline,
                        color: Colors.red.shade600,
                      ),
                    ),
                  ),
                ],
              );
            }),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: 8,
            children: [
              Semantics(
                identifier: 'customerDetail.cancelEditCustomer',
                button: true,
                child: TextButton(
                  onPressed: isSaving ? null : onCancel,
                  child: const Text('Cancelar'),
                ),
              ),
              Semantics(
                identifier: 'customerDetail.saveEditCustomer',
                button: true,
                child: FilledButton.icon(
                  onPressed: isSaving ? null : onSave,
                  icon: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check, size: 18),
                  label: const Text('Salvar alterações'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CustomerGenderField extends StatelessWidget {
  final bool documentIsCnpj;
  final String? selectedGender;
  final ValueChanged<String?> onGenderChanged;

  const _CustomerGenderField({
    required this.documentIsCnpj,
    required this.selectedGender,
    required this.onGenderChanged,
  });

  @override
  Widget build(BuildContext context) {
    final field = CustomDropdownButtonFormField(
      // Recriar ao alternar CPF/CNPJ descarta o sexo escolhido antes de o
      // documento virar CNPJ.
      key: ValueKey('customerDetail.gender.$documentIsCnpj'),
      semanticsIdentifier: 'customerDetail.gender',
      headerLabel: documentIsCnpj ? 'Sexo' : 'Sexo *',
      hintText: documentIsCnpj ? 'Não se aplica a CNPJ' : 'Selecione',
      initialValue: selectedGender,
      items: customerGenderItems,
      enabled: !documentIsCnpj,
      // Padding vertical ajustado para empatar a altura (46) com o
      // CustomTextField ao lado (body 15px) e manter o texto alinhado.
      contentPadding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
      onChanged: onGenderChanged,
      validator: documentIsCnpj
          ? null
          : FormValidators.required('Por favor, selecione o sexo'),
    );
    if (!documentIsCnpj) return field;
    // Mesmo padrão do cadastro: o campo continua visível, bloqueado, com a
    // explicação de que pessoa jurídica não possui sexo.
    return Tooltip(
      message:
          'CNPJ identifica pessoa jurídica, que não possui sexo. '
          'O campo fica desabilitado.',
      waitDuration: const Duration(milliseconds: 300),
      child: field,
    );
  }
}

class _MetricSpec {
  final IconData icon;
  final String label;
  final int value;

  const _MetricSpec({
    required this.icon,
    required this.label,
    required this.value,
  });
}

class _NameBlock extends StatelessWidget {
  final String name;
  final TextStyle style;

  const _NameBlock({required this.name, this.style = WsTextStyles.h3});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ficha do Cliente',
          style: WsTextStyles.caption.copyWith(color: WsColors.textSecondary),
        ),
        Text(name, style: style),
      ],
    );
  }
}

/// D-12 · E · Lista de dados: cabeçalho com nome e totais como etiquetas; abaixo,
/// duas colunas sem caixas — "Identificação" e "Contatos" — no formato
/// rótulo / valor alinhados.
class _DefinitionListHeader extends StatelessWidget {
  final String name;
  final List<_InfoSpec> idInfo;
  final List<_InfoSpec> phoneInfo;
  final String? notes;
  final List<_MetricSpec> metrics;
  final Widget actions;

  const _DefinitionListHeader({
    required this.name,
    required this.idInfo,
    required this.phoneInfo,
    this.notes,
    required this.metrics,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return _HeaderShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          WsHeaderRow(
            leading: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                _NameBlock(name: name, style: WsTextStyles.h2),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final m in metrics)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: WsColors.primaryTint,
                          borderRadius: BorderRadius.circular(WsRadius.pill),
                        ),
                        child: Text(
                          '${m.value} ${m.label}',
                          style: WsTextStyles.body2.copyWith(
                            color: WsColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            trailing: actions,
          ),
          const Divider(height: 1, color: WsColors.border),
          Wrap(
            spacing: 48,
            runSpacing: 16,
            children: [
              _DefinitionColumn(title: 'Identificação', items: idInfo),
              _DefinitionColumn(title: 'Contatos', items: phoneInfo),
            ],
          ),
          if (notes != null) ...[
            const Divider(height: 1, color: WsColors.border),
            Semantics(
              identifier: 'customerDetail.notes',
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Row(
                    spacing: 6,
                    children: [
                      const Icon(
                        Icons.sticky_note_2_outlined,
                        size: 16,
                        color: WsColors.textMuted,
                      ),
                      Text(
                        'OBSERVAÇÃO',
                        style: WsTextStyles.caption.copyWith(
                          color: WsColors.textMuted,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    notes!,
                    style: WsTextStyles.body2.copyWith(
                      color: WsColors.textPrimary,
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

class _DefinitionColumn extends StatelessWidget {
  final String title;
  final List<_InfoSpec> items;

  const _DefinitionColumn({required this.title, required this.items});

  Future<void> _copy(_InfoSpec item) async {
    await Clipboard.setData(ClipboardData(text: item.copyValue!));
    SnackBarUtil().showSuccess('${item.label} copiado');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          title.toUpperCase(),
          style: WsTextStyles.caption.copyWith(
            color: WsColors.textMuted,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
        for (final i in items)
          _DefinitionRow(
            item: i,
            onCopy: i.copyValue == null ? null : () => unawaited(_copy(i)),
          ),
      ],
    );
  }
}

/// Linha rótulo / valor / atalhos. Cabe numa linha com o rótulo de 150 px
/// (desktop, sem mudança) ou encolhendo até [_minInlineLabelWidth]; se nem
/// isso couber, o rótulo vai para a linha de cima e o valor quebra, com copiar
/// e WhatsApp sempre na mesma linha do valor.
class _DefinitionRow extends StatelessWidget {
  final _InfoSpec item;
  final VoidCallback? onCopy;

  const _DefinitionRow({required this.item, this.onCopy});

  static const double _labelWidth = 150;
  static const double _minInlineLabelWidth = 96;
  static const double _copyButtonWidth = 28;
  static const double _mobileBreakpoint = 600;

  static final TextStyle _labelStyle = WsTextStyles.body2.copyWith(
    color: WsColors.textSecondary,
  );
  static final TextStyle _valueStyle = WsTextStyles.body2.copyWith(
    fontWeight: FontWeight.w600,
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: item.semanticsIdentifier,
      container: item.semanticsIdentifier != null,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (_fitsInline(context, constraints.maxWidth)) {
            return _InlineDefinitionRow(item: item, onCopy: onCopy);
          }
          return _StackedDefinitionRow(item: item, onCopy: onCopy);
        },
      ),
    );
  }

  /// Mede o valor com a fonte efetiva e a escala do usuário. Os atalhos usam
  /// as mesmas larguras de [_DefinitionActions] e de [WhatsAppActionButton]
  /// (44 px no mobile, 28 px no desktop).
  bool _fitsInline(BuildContext context, double maxWidth) {
    final painter = TextPainter(
      text: TextSpan(
        text: item.value,
        style: DefaultTextStyle.of(context).style.merge(_valueStyle),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final valueWidth = painter.width;
    painter.dispose();

    final copyWidth = onCopy != null ? _copyButtonWidth : 0.0;
    final phone = item.whatsappPhone;
    final showsWhatsApp =
        item.whatsappSemanticsIdentifier != null &&
        phone != null &&
        WhatsAppLink.normalizePhone(phone) != null;
    final isMobile = MediaQuery.sizeOf(context).width < _mobileBreakpoint;
    final whatsappWidth = showsWhatsApp ? (isMobile ? 44.0 : 28.0) : 0.0;

    return _minInlineLabelWidth + valueWidth + copyWidth + whatsappWidth <=
        maxWidth;
  }
}

/// Linha única: o rótulo ocupa 150 px e encolhe (com reticências) quando a
/// coluna aperta; valor e atalhos mantêm o tamanho natural.
class _InlineDefinitionRow extends StatelessWidget {
  final _InfoSpec item;
  final VoidCallback? onCopy;

  const _InlineDefinitionRow({required this.item, this.onCopy});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: SizedBox(
            width: _DefinitionRow._labelWidth,
            child: Text(
              item.label,
              overflow: TextOverflow.ellipsis,
              style: _DefinitionRow._labelStyle,
            ),
          ),
        ),
        Text(item.value, style: _DefinitionRow._valueStyle),
        _DefinitionActions(item: item, onCopy: onCopy),
      ],
    );
  }
}

/// Rótulo na linha de cima; o valor quebra dentro do espaço que sobra e os
/// atalhos continuam ao lado dele.
class _StackedDefinitionRow extends StatelessWidget {
  final _InfoSpec item;
  final VoidCallback? onCopy;

  const _StackedDefinitionRow({required this.item, this.onCopy});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: WsSpacing.xs,
      children: [
        Text(item.label, style: _DefinitionRow._labelStyle),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(item.value, style: _DefinitionRow._valueStyle),
            ),
            _DefinitionActions(item: item, onCopy: onCopy),
          ],
        ),
      ],
    );
  }
}

/// Copiar e WhatsApp de uma linha. Ambos ficam sempre visíveis e tocáveis.
class _DefinitionActions extends StatelessWidget {
  final _InfoSpec item;
  final VoidCallback? onCopy;

  const _DefinitionActions({required this.item, this.onCopy});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onCopy != null)
          Semantics(
            identifier: item.copySemanticsIdentifier,
            button: true,
            label: 'Copiar ${item.label}',
            child: IconButton(
              tooltip: 'Copiar',
              onPressed: onCopy,
              icon: const Icon(Icons.copy_rounded, size: 16),
              color: WsColors.textMuted,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            ),
          ),
        if (item.whatsappPhone != null &&
            item.whatsappSemanticsIdentifier != null)
          WhatsAppActionButton(
            phone: item.whatsappPhone!,
            phoneLabel: item.label,
            semanticsIdentifier: item.whatsappSemanticsIdentifier!,
          ),
      ],
    );
  }
}
