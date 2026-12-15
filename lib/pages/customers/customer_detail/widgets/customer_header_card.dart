import 'dart:async';
import 'dart:math' as math;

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
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_header_row.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_dropdown_button_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_action_button.dart';
import 'package:material_symbols_icons/symbols.dart';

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

  /// Layout compacto do celular (Stitch "Detalhe do Cliente — Mobile"): o
  /// card vira seções empilhadas e a edição fica sem o rodapé interno (o
  /// rodapé fixo da página traz Cancelar/Salvar).
  final bool compact;

  /// Avisa a página quando o modo de edição entra ou sai (para o rodapé
  /// fixo do celular alternar entre "Nova OS" e Cancelar/Salvar).
  final ValueChanged<bool>? onEditingChanged;

  const CustomerHeaderCard({
    super.key,
    required this.customer,
    required this.physicalDeviceCount,
    required this.totalOrdersCount,
    this.isSaving = false,
    required this.onSaveCustomer,
    this.compact = false,
    this.onEditingChanged,
  });

  @override
  State<CustomerHeaderCard> createState() => CustomerHeaderCardState();
}

class CustomerHeaderCardState extends State<CustomerHeaderCard> {
  static const double _twoColumnBreakpoint = 720;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isEditing = false;

  late TextEditingController _nameController;
  late TextEditingController _cpfController;
  late TextEditingController _emailController;
  late TextEditingController _mainPhoneController;
  late TextEditingController _notesController;
  late List<_SecondaryPhoneControllers> _secondaryPhoneControllers;

  /// CNPJ é pessoa jurídica: o campo "Sexo" fica bloqueado e não é enviado.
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

  bool get isEditing => _isEditing;

  void startEditing() => _startEditing();

  void cancelEditing() => _cancelEditing();

  Future<void> saveEditing() => _saveEditing();

  void _startEditing() {
    _disposeControllers();
    _initControllers();
    setState(() => _isEditing = true);
    widget.onEditingChanged?.call(true);
  }

  void _cancelEditing() {
    _disposeControllers();
    _initControllers();
    setState(() => _isEditing = false);
    widget.onEditingChanged?.call(false);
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
      widget.onEditingChanged?.call(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isEditing) {
      final editForm = _CustomerEditForm(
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
        onGenderChanged: (value) => setState(() => _selectedGender = value),
        isSaving: widget.isSaving,
        onAddSecondaryPhone: _addSecondaryPhone,
        onRemoveSecondaryPhone: _removeSecondaryPhone,
        compact: widget.compact,
      );
      if (widget.compact) {
        return _EditCardShell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _EditCardHeader(compact: true),
              const Divider(height: 1, color: WsColors.border),
              Padding(padding: const EdgeInsets.all(16), child: editForm),
            ],
          ),
        );
      }
      return _EditCardShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _EditCardHeader(),
            const Divider(height: 1, color: WsColors.border),
            LayoutBuilder(
              builder: (context, constraints) {
                final horizontal = constraints.maxWidth < 640 ? 20.0 : 24.0;
                return Padding(
                  padding: EdgeInsets.all(horizontal),
                  child: editForm,
                );
              },
            ),
            const Divider(height: 1, color: WsColors.border),
            LayoutBuilder(
              builder: (context, constraints) {
                final horizontal = constraints.maxWidth < 640 ? 20.0 : 24.0;
                return Container(
                  width: double.infinity,
                  color: WsColors.surfaceSubtle.withValues(alpha: 0.4),
                  padding: EdgeInsets.symmetric(
                    horizontal: horizontal,
                    vertical: 14,
                  ),
                  child: _EditFooterActions(
                    isSaving: widget.isSaving,
                    onCancel: _cancelEditing,
                    onSave: () => unawaited(_saveEditing()),
                  ),
                );
              },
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
        label: documentIsCnpj ? 'CNPJ' : 'CPF',
        value: formattedDocument,
        mono: true,
        copyValue: document.isEmpty ? null : formattedDocument,
        copySemanticsIdentifier: 'customerDetail.copyDocument',
      ),
      // Q8: a linha continua visível para CNPJ, com "—", porque pessoa
      // jurídica não tem sexo e a ausência da linha parecia dado faltando.
      _InfoSpec(
        label: 'Sexo',
        value: gender ?? '—',
        semanticsIdentifier: 'customerDetail.gender',
      ),
      _InfoSpec(label: 'E-mail', value: emailText.isEmpty ? '—' : emailText),
    ];

    final phoneInfo = widget.customer.phones
        .map(
          (phone) => _InfoSpec(
            label: (phone.name ?? '').trim().isNotEmpty
                ? phone.name!.trim()
                : (phone.main ? 'Principal' : 'Secundário'),
            value: BrFormat.phone(phone.number),
            mono: true,
            isMain: phone.main,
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

    if (widget.compact) {
      return _DetailCardShell(
        child: _buildCompactView(idInfo, phoneInfo, notes),
      );
    }

    return _DetailCardShell(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final horizontal = constraints.maxWidth < 640 ? 20.0 : 24.0;
          final identification = Padding(
            padding: EdgeInsets.all(horizontal),
            child: _DefinitionColumn(
              title: 'IDENTIFICAÇÃO',
              children: [
                for (final item in idInfo) _IdentificationRow(item: item),
              ],
            ),
          );
          final contacts = Padding(
            padding: EdgeInsets.all(horizontal),
            child: _ContactsColumn(items: phoneInfo),
          );
          final useTwoColumns = constraints.maxWidth >= _twoColumnBreakpoint;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.all(horizontal),
                child: _ViewHeader(
                  name: widget.customer.name,
                  metrics: [
                    _MetricSpec(
                      label: 'aparelhos físicos',
                      value: widget.physicalDeviceCount,
                      highlighted: false,
                    ),
                    _MetricSpec(
                      label: 'ordens de serviço',
                      value: widget.totalOrdersCount,
                      highlighted: true,
                    ),
                  ],
                  onEdit: _startEditing,
                ),
              ),
              const Divider(height: 1, color: WsColors.border),
              if (useTwoColumns)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: identification),
                    Expanded(
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          border: Border(
                            left: BorderSide(color: WsColors.border),
                          ),
                        ),
                        child: contacts,
                      ),
                    ),
                  ],
                )
              else ...[
                identification,
                const Divider(height: 1, color: WsColors.border),
                contacts,
              ],
              if (notes.isNotEmpty) ...[
                const Divider(height: 1, color: WsColors.border),
                _NotesFooter(notes: notes, horizontal: horizontal),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildCompactView(
    List<_InfoSpec> idInfo,
    List<_InfoSpec> phoneInfo,
    String notes,
  ) {
    final metrics = [
      _MetricSpec(
        label: 'aparelhos físicos',
        value: widget.physicalDeviceCount,
        highlighted: false,
      ),
      _MetricSpec(
        label: 'ordens de serviço',
        value: widget.totalOrdersCount,
        highlighted: true,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ficha do Cliente',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.labelMd.copyWith(
                        color: WsColors.textMuted,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Semantics(
                    identifier: 'customerDetail.editCustomer',
                    button: true,
                    child: Tooltip(
                      message: 'Editar cliente',
                      child: IconButton(
                        onPressed: _startEditing,
                        icon: const Icon(Symbols.edit, size: 20),
                        style: IconButton.styleFrom(
                          fixedSize: const Size(44, 44),
                          minimumSize: const Size(44, 44),
                          padding: EdgeInsets.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: WsColors.primary,
                          backgroundColor: WsColors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(WsRadius.sm),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                widget.customer.name,
                style: WsTextStyles.headlineMd.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              Wrap(
                spacing: WsSpacing.sm,
                runSpacing: 6,
                children: [
                  for (final metric in metrics) _MetricPill(metric: metric),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: WsColors.border),
        Padding(
          padding: const EdgeInsets.all(16),
          child: _DefinitionColumn(
            title: 'IDENTIFICAÇÃO',
            compact: true,
            children: [
              for (final item in idInfo)
                _IdentificationRow(item: item, compact: true),
            ],
          ),
        ),
        const Divider(height: 1, color: WsColors.border),
        Padding(
          padding: const EdgeInsets.all(16),
          child: _ContactsColumn(items: phoneInfo, compact: true),
        ),
        if (notes.isNotEmpty) ...[
          const Divider(height: 1, color: WsColors.border),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Semantics(
              identifier: 'customerDetail.notes',
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Text(
                    'OBSERVAÇÃO',
                    style: WsTextStyles.labelMd.copyWith(
                      color: WsColors.textMuted,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    notes,
                    style: WsTextStyles.bodySm.copyWith(
                      color: WsColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _InfoSpec {
  final String label;
  final String value;
  final bool mono;
  final bool isMain;

  /// Quando presente, a linha ganha um botão de copiar este texto.
  final String? copyValue;
  final String? copySemanticsIdentifier;
  final String? semanticsIdentifier;

  /// Telefone da linha; quando presente, a linha ganha o atalho `wa.me`.
  final String? whatsappPhone;
  final String? whatsappSemanticsIdentifier;

  const _InfoSpec({
    required this.label,
    required this.value,
    this.mono = false,
    this.isMain = false,
    this.copyValue,
    this.copySemanticsIdentifier,
    this.semanticsIdentifier,
    this.whatsappPhone,
    this.whatsappSemanticsIdentifier,
  });
}

class _MetricSpec {
  final String label;
  final int value;
  final bool highlighted;

  const _MetricSpec({
    required this.label,
    required this.value,
    required this.highlighted,
  });
}

class _DetailCardShell extends StatelessWidget {
  final Widget child;

  const _DetailCardShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return WsCard(padding: EdgeInsets.zero, child: child);
  }
}

class _EditCardShell extends StatelessWidget {
  final Widget child;

  const _EditCardShell({required this.child});

  @override
  Widget build(BuildContext context) {
    return WsCard(padding: EdgeInsets.zero, child: child);
  }
}

class _EditCardHeader extends StatelessWidget {
  final bool compact;

  const _EditCardHeader({this.compact = false});

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Text(
          'Editar cliente',
          style: WsTextStyles.headlineMd.copyWith(color: WsColors.textPrimary),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth < 640 ? 20.0 : 24.0;
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontal,
            vertical: WsSpacing.lg,
          ),
          child: Row(
            spacing: 10,
            children: [
              const Icon(Symbols.edit, size: 20, color: WsColors.primary),
              Expanded(
                child: Text(
                  'Editar cliente',
                  style: WsTextStyles.headlineMd.copyWith(
                    color: WsColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ViewHeader extends StatelessWidget {
  final String name;
  final List<_MetricSpec> metrics;
  final VoidCallback onEdit;

  const _ViewHeader({
    required this.name,
    required this.metrics,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return WsHeaderRow(
      leading: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.sm,
        children: [
          Text(
            'Ficha do Cliente',
            style: WsTextStyles.labelMd.copyWith(
              color: WsColors.textMuted,
              letterSpacing: 0.8,
            ),
          ),
          Wrap(
            spacing: WsSpacing.md,
            runSpacing: WsSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                name,
                style: WsTextStyles.displaySm.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              Wrap(
                spacing: WsSpacing.sm,
                runSpacing: 6,
                children: [
                  for (final metric in metrics) _MetricPill(metric: metric),
                ],
              ),
            ],
          ),
        ],
      ),
      trailing: Semantics(
        identifier: 'customerDetail.editCustomer',
        button: true,
        child: OutlinedButton.icon(
          onPressed: onEdit,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: WsTextStyles.bodySm.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          icon: const Icon(Symbols.edit, size: 16, color: WsColors.primary),
          label: const Text('Editar cliente'),
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  final _MetricSpec metric;

  const _MetricPill({required this.metric});

  @override
  Widget build(BuildContext context) {
    final foreground = metric.highlighted
        ? WsColors.primary
        : WsColors.textSecondary;
    final background = metric.highlighted
        ? WsColors.primaryTint
        : WsColors.surfaceContainerLow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: ShapeDecoration(
        color: background,
        shape: StadiumBorder(
          side: metric.highlighted
              ? BorderSide.none
              : const BorderSide(color: WsColors.border),
        ),
      ),
      child: Text(
        '${metric.value} ${metric.label}',
        style: WsTextStyles.labelMd.copyWith(
          color: foreground,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _DefinitionColumn extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final bool compact;

  const _DefinitionColumn({
    required this.title,
    required this.children,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final titleWidget = Text(
      title,
      style: WsTextStyles.labelMd.copyWith(
        color: WsColors.textMuted,
        letterSpacing: 0.8,
      ),
    );
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          titleWidget,
          const SizedBox(height: 12),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            children[i],
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.xs,
      children: [
        titleWidget,
        const SizedBox(height: WsSpacing.sm),
        ...children,
      ],
    );
  }
}

class _ContactsColumn extends StatelessWidget {
  final List<_InfoSpec> items;
  final bool compact;

  const _ContactsColumn({required this.items, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final titleWidget = Text(
      'CONTATOS',
      style: WsTextStyles.labelMd.copyWith(
        color: WsColors.textMuted,
        letterSpacing: 0.8,
      ),
    );
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          titleWidget,
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _ContactRow(item: items[i], compact: true),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.xs,
      children: [
        titleWidget,
        const SizedBox(height: WsSpacing.sm),
        for (final item in items) _ContactRow(item: item),
      ],
    );
  }
}

class _NotesFooter extends StatelessWidget {
  final String notes;
  final double horizontal;

  const _NotesFooter({required this.notes, required this.horizontal});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'customerDetail.notes',
      container: true,
      child: Container(
        color: WsColors.surfaceSubtle,
        padding: EdgeInsets.symmetric(
          horizontal: horizontal,
          vertical: WsSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.sm,
          children: [
            Text(
              'OBSERVAÇÃO',
              style: WsTextStyles.labelMd.copyWith(
                color: WsColors.textMuted,
                letterSpacing: 0.8,
              ),
            ),
            Text(
              '•',
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
            ),
            Expanded(
              child: Text(
                notes,
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Linha de identificação: rótulo à esquerda, valor e ações à direita. O valor
/// quebra à direita dentro do espaço disponível (ex.: e-mail longo).
class _IdentificationRow extends StatelessWidget {
  final _InfoSpec item;
  final bool compact;

  const _IdentificationRow({required this.item, this.compact = false});

  static final TextStyle _labelStyle = WsTextStyles.bodySm.copyWith(
    color: WsColors.textSecondary,
  );

  static final TextStyle _boldValueStyle = WsTextStyles.bodySm.copyWith(
    color: WsColors.textPrimary,
    fontWeight: FontWeight.w500,
  );

  static final TextStyle _monoValueStyle = WsTextStyles.monoMd.copyWith(
    fontWeight: FontWeight.w500,
  );

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: item.copyValue!));
    SnackBarUtil().showSuccess('${item.label} copiado');
  }

  @override
  Widget build(BuildContext context) {
    final valueStyle = item.mono ? _monoValueStyle : _boldValueStyle;
    if (compact) {
      final hasCopy = item.copyValue != null;
      return Semantics(
        identifier: item.semanticsIdentifier,
        container: item.semanticsIdentifier != null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 12,
          children: [
            Text(item.label, style: _labelStyle),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        item.value,
                        textAlign: TextAlign.right,
                        style: valueStyle,
                      ),
                    ),
                    if (hasCopy) ...[
                      const SizedBox(width: 8),
                      _DefinitionActions(
                        item: item,
                        compact: true,
                        onCopy: () => unawaited(_copy()),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Semantics(
      identifier: item.semanticsIdentifier,
      container: item.semanticsIdentifier != null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: WsSpacing.md,
        children: [
          Text(item.label, style: _labelStyle),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      item.value,
                      textAlign: TextAlign.right,
                      style: valueStyle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  _DefinitionActions(
                    item: item,
                    onCopy: item.copyValue == null
                        ? null
                        : () => unawaited(_copy()),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final _InfoSpec item;
  final bool compact;

  const _ContactRow({required this.item, this.compact = false});

  static final TextStyle _numberStyle = WsTextStyles.monoMd.copyWith(
    fontWeight: FontWeight.w500,
  );

  static final TextStyle _chipTextStyle = WsTextStyles.labelMd.copyWith(
    color: WsColors.textSecondary,
  );

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: item.copyValue!));
    SnackBarUtil().showSuccess('${item.label} copiado');
  }

  double _measure(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final actions = _DefinitionActions(
      item: item,
      compact: compact,
      onCopy: item.copyValue == null ? null : () => unawaited(_copy()),
    );
    if (compact) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        spacing: 8,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.labelMd.copyWith(
                    color: item.isMain
                        ? WsColors.success
                        : WsColors.textSecondary,
                  ),
                ),
                Text(item.value, style: _numberStyle, softWrap: true),
              ],
            ),
          ),
          actions,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: WsSpacing.sm,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final numberWidth =
                  _measure(context, item.value, _numberStyle) + 1;
              final naturalChipWidth =
                  _measure(context, item.label, _chipTextStyle).ceilToDouble() +
                  18;
              final availableForChip = constraints.maxWidth - numberWidth - 10;
              if (availableForChip >= 24) {
                final chipWidth = math.min(naturalChipWidth, availableForChip);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: chipWidth,
                      child: _PhoneLabelChip(
                        label: item.label,
                        isMain: item.isMain,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(item.value, style: _numberStyle),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: WsSpacing.xs,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.max(
                        0,
                        math.min(naturalChipWidth, constraints.maxWidth),
                      ),
                    ),
                    child: _PhoneLabelChip(
                      label: item.label,
                      isMain: item.isMain,
                    ),
                  ),
                  Text(item.value, style: _numberStyle, softWrap: true),
                ],
              );
            },
          ),
        ),
        actions,
      ],
    );
  }
}

class _PhoneLabelChip extends StatelessWidget {
  final String label;
  final bool isMain;

  const _PhoneLabelChip({required this.label, required this.isMain});

  @override
  Widget build(BuildContext context) {
    final foreground = isMain ? WsColors.success : WsColors.textSecondary;
    final background = isMain
        ? WsColors.successTint
        : WsColors.surfaceContainerLow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: ShapeDecoration(
        color: background,
        shape: StadiumBorder(
          side: isMain
              ? BorderSide.none
              : const BorderSide(color: WsColors.border),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: WsTextStyles.labelMd.copyWith(color: foreground),
      ),
    );
  }
}

/// Copiar e WhatsApp de uma linha. Ambos ficam sempre visíveis e tocáveis.
class _DefinitionActions extends StatelessWidget {
  final _InfoSpec item;
  final VoidCallback? onCopy;
  final bool compact;

  const _DefinitionActions({
    required this.item,
    this.onCopy,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final showsWhatsApp =
        item.whatsappPhone != null &&
        item.whatsappSemanticsIdentifier != null &&
        WhatsAppLink.normalizePhone(item.whatsappPhone) != null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 6,
      children: [
        if (onCopy != null)
          Semantics(
            identifier: item.copySemanticsIdentifier,
            button: true,
            label: 'Copiar ${item.label}',
            child: Tooltip(
              message: 'Copiar ${item.label}',
              child: IconButton(
                onPressed: onCopy,
                icon: Icon(Symbols.content_copy, size: compact ? 18 : 14),
                style: IconButton.styleFrom(
                  fixedSize: compact ? const Size(44, 44) : const Size(24, 24),
                  minimumSize: compact
                      ? const Size(44, 44)
                      : const Size(24, 24),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: WsColors.textSecondary,
                  backgroundColor: WsColors.surface,
                  side: const BorderSide(color: WsColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      compact ? WsRadius.sm : WsRadius.xs,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (showsWhatsApp)
          DecoratedBox(
            decoration: BoxDecoration(
              color: WsColors.successTint,
              borderRadius: BorderRadius.circular(
                compact ? WsRadius.sm : WsRadius.xs,
              ),
              border: Border.all(
                color: WsColors.success.withValues(alpha: 0.25),
              ),
            ),
            child: WhatsAppActionButton(
              phone: item.whatsappPhone!,
              phoneLabel: item.label,
              semanticsIdentifier: item.whatsappSemanticsIdentifier!,
              desktopButtonSize: compact ? null : const Size(24, 24),
              desktopIconSize: compact ? null : 16,
            ),
          ),
      ],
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
  final bool compact;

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
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.lg,
        children: [
          CustomTextField(
            semanticsIdentifier: 'customerDetail.editName',
            headerLabel: 'Nome *',
            controller: nameController,
            validator: FormValidators.name,
          ),
          _ResponsivePair(
            compact: compact,
            left: CustomTextField(
              semanticsIdentifier: 'customerDetail.editCpf',
              headerLabel: 'CPF/CNPJ *',
              controller: cpfController,
              inputFormatters: [CpfCnpjFormatter()],
              onChanged: onDocumentChanged,
              validator: FormValidators.cpfCnpj,
            ),
            right: _CustomerGenderField(
              documentIsCnpj: documentIsCnpj,
              selectedGender: selectedGender,
              onGenderChanged: onGenderChanged,
            ),
          ),
          _ResponsivePair(
            compact: compact,
            left: CustomTextField(
              semanticsIdentifier: 'customerDetail.editEmail',
              headerLabel: 'E-mail',
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              validator: FormValidators.optionalEmail,
            ),
            right: CustomTextField(
              semanticsIdentifier: 'customerDetail.editMainPhone',
              headerLabel: '$mainPhoneLabel *',
              controller: mainPhoneController,
              inputFormatters: [PhoneNumberFormatter()],
              keyboardType: TextInputType.phone,
              validator: FormValidators.mainPhone,
            ),
          ),
          _SecondaryPhonesEditor(
            controllers: secondaryPhoneControllers,
            isSaving: isSaving,
            onAdd: onAddSecondaryPhone,
            onRemove: onRemoveSecondaryPhone,
            compact: compact,
          ),
          CustomTextField(
            semanticsIdentifier: 'customerDetail.editNotes',
            headerLabel: 'Observação do cliente (opcional)',
            hintText: 'Ex.: Prefere contato por WhatsApp; só retira à tarde',
            controller: notesController,
            maxLines: 3,
            maxLength: customerNotesMaxLength,
            validator: validateCustomerNotes,
          ),
        ],
      ),
    );
  }
}

class _ResponsivePair extends StatelessWidget {
  static const double _breakpoint = 600;

  final Widget left;
  final Widget right;
  final bool compact;

  const _ResponsivePair({
    required this.left,
    required this.right,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (compact || constraints.maxWidth < _breakpoint) {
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
}

class _SecondaryPhonesEditor extends StatelessWidget {
  final List<_SecondaryPhoneControllers> controllers;
  final bool isSaving;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final bool compact;

  const _SecondaryPhonesEditor({
    required this.controllers,
    required this.isSaving,
    required this.onAdd,
    required this.onRemove,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = Text(
      'Telefones secundários',
      style: WsTextStyles.bodySm.copyWith(
        color: WsColors.textPrimary,
        fontWeight: FontWeight.w500,
      ),
    );
    final addButton = Semantics(
      identifier: 'customerDetail.addSecondaryPhone',
      button: true,
      child: compact
          ? TextButton(
              onPressed: onAdd,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8),
                minimumSize: const Size(0, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: WsTextStyles.labelMd.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('+ Adicionar telefone'),
            )
          : TextButton.icon(
              onPressed: onAdd,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: WsTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              icon: const Icon(Symbols.add, size: 16),
              label: const Text('Adicionar telefone'),
            ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: WsSpacing.md,
      children: [
        if (compact)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: WsSpacing.sm,
            runSpacing: WsSpacing.xs,
            children: [label, addButton],
          )
        else
          Row(
            spacing: WsSpacing.sm,
            children: [
              Expanded(child: label),
              addButton,
            ],
          ),
        if (controllers.isEmpty)
          Text(
            'Nenhum telefone secundário cadastrado.',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
          )
        else
          ...List.generate(controllers.length, (index) {
            final entry = controllers[index];
            return _SecondaryPhoneRow(
              index: index,
              entry: entry,
              compact: compact,
              onRemove: () => onRemove(index),
            );
          }),
      ],
    );
  }
}

class _SecondaryPhoneRow extends StatelessWidget {
  static const double _rowBreakpoint = 520;

  final int index;
  final _SecondaryPhoneControllers entry;
  final VoidCallback onRemove;
  final bool compact;

  const _SecondaryPhoneRow({
    required this.index,
    required this.entry,
    required this.onRemove,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final nameField = CustomTextField(
      semanticsIdentifier: 'customerDetail.editSecondaryPhoneName.$index',
      headerLabel: 'Nome / Rótulo',
      hintText: 'Ex.: Almoxarifado, Recado...',
      controller: entry.nameController,
    );
    final numberField = CustomTextField(
      semanticsIdentifier: 'customerDetail.editSecondaryPhoneNumber.$index',
      headerLabel: 'Número *',
      hintText: '(11) 99999-9999',
      controller: entry.numberController,
      inputFormatters: [PhoneNumberFormatter()],
      keyboardType: TextInputType.phone,
      validator: FormValidators.mainPhone,
    );
    final deleteButton = Semantics(
      identifier: 'customerDetail.removeSecondaryPhone.$index',
      button: true,
      child: Tooltip(
        message: 'Remover telefone',
        child: IconButton(
          onPressed: onRemove,
          icon: Icon(Symbols.delete, size: compact ? 20 : 18),
          style: IconButton.styleFrom(
            fixedSize: compact ? const Size(40, 40) : const Size(36, 36),
            minimumSize: compact ? const Size(40, 40) : const Size(36, 36),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: compact ? WsColors.danger : WsColors.textMuted,
            backgroundColor: compact ? WsColors.dangerTint : WsColors.surface,
            side: BorderSide(
              color: compact ? WsColors.dangerBorder : WsColors.border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(WsRadius.sm),
            ),
          ),
        ),
      ),
    );

    if (compact) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: WsColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          border: Border.all(color: WsColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            nameField,
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 8,
              children: [
                Expanded(child: numberField),
                deleteButton,
              ],
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _rowBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.md,
            children: [
              nameField,
              numberField,
              Align(alignment: Alignment.centerRight, child: deleteButton),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: WsSpacing.md,
          children: [
            Expanded(flex: 5, child: nameField),
            Expanded(flex: 6, child: numberField),
            deleteButton,
          ],
        );
      },
    );
  }
}

class _EditFooterActions extends StatelessWidget {
  final bool isSaving;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _EditFooterActions({
    required this.isSaving,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 10,
      runSpacing: WsSpacing.sm,
      children: [
        Semantics(
          identifier: 'customerDetail.cancelEditCustomer',
          button: true,
          child: OutlinedButton(
            onPressed: isSaving ? null : onCancel,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              minimumSize: const Size(0, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: WsTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            child: const Text('Cancelar'),
          ),
        ),
        Semantics(
          identifier: 'customerDetail.saveEditCustomer',
          button: true,
          child: FilledButton.icon(
            onPressed: isSaving ? null : onSave,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              minimumSize: const Size(0, 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: WsTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            icon: isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: WsColors.onPrimary,
                    ),
                  )
                : const Icon(Symbols.check, size: 18),
            label: const Text('Salvar alterações'),
          ),
        ),
      ],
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
