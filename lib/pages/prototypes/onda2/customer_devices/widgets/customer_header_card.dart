import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_header_row.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/cpf_formatter.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/phone_number_formatter.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_mock_data.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

class _SecondaryPhoneControllers {
  final TextEditingController nameController;
  final TextEditingController numberController;

  _SecondaryPhoneControllers({String name = '', String number = ''})
    : nameController = TextEditingController(text: name),
      numberController = TextEditingController(text: number);

  void dispose() {
    nameController.dispose();
    numberController.dispose();
  }
}

class CustomerHeaderCard extends StatefulWidget {
  final ProtoCustomerProfile customer;
  final int physicalDeviceCount;
  final int totalOrdersCount;
  final ValueChanged<ProtoCustomerProfile> onCustomerUpdated;
  final VoidCallback onResetMock;

  const CustomerHeaderCard({
    super.key,
    required this.customer,
    required this.physicalDeviceCount,
    required this.totalOrdersCount,
    required this.onCustomerUpdated,
    required this.onResetMock,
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
  late List<_SecondaryPhoneControllers> _secondaryPhoneControllers;

  ProtoCustomerPhone get _mainPhone => widget.customer.phones.firstWhere(
    (p) => p.isMain,
    orElse: () =>
        const ProtoCustomerPhone(name: 'Principal', number: '', isMain: true),
  );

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
      text: BrFormat.cpf(widget.customer.cpf),
    );
    _emailController = TextEditingController(text: widget.customer.email);
    _mainPhoneController = TextEditingController(
      text: BrFormat.phone(_mainPhone.number),
    );
    _secondaryPhoneControllers = widget.customer.phones
        .where((p) => !p.isMain)
        .map(
          (p) => _SecondaryPhoneControllers(
            name: p.name,
            number: BrFormat.phone(p.number),
          ),
        )
        .toList();
  }

  void _disposeControllers() {
    _nameController.dispose();
    _cpfController.dispose();
    _emailController.dispose();
    _mainPhoneController.dispose();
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

  void _saveEditing() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final updatedPhones = <ProtoCustomerPhone>[
      _mainPhone.copyWith(
        number: BrFormat.digitsOnly(_mainPhoneController.text),
      ),
      ..._secondaryPhoneControllers.map(
        (entry) => ProtoCustomerPhone(
          name: entry.nameController.text.trim().isEmpty
              ? 'Secundário'
              : entry.nameController.text.trim(),
          number: BrFormat.digitsOnly(entry.numberController.text),
          isMain: false,
        ),
      ),
    ];

    final updated = widget.customer.copyWith(
      name: _nameController.text.trim(),
      cpf: BrFormat.digitsOnly(_cpfController.text),
      email: _emailController.text.trim(),
      phones: updatedPhones,
    );

    setState(() => _isEditing = false);
    widget.onCustomerUpdated(updated);
  }

  @override
  Widget build(BuildContext context) {
    final actions = _HeaderActions(
      isEditing: _isEditing,
      onEdit: _startEditing,
      onReset: widget.onResetMock,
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
              mainPhoneLabel: _mainPhone.name,
              mainPhoneController: _mainPhoneController,
              secondaryPhoneControllers: _secondaryPhoneControllers,
              onAddSecondaryPhone: _addSecondaryPhone,
              onRemoveSecondaryPhone: _removeSecondaryPhone,
              onCancel: _cancelEditing,
              onSave: _saveEditing,
            ),
          ],
        ),
      );
    }

    final info = <_InfoSpec>[
      _InfoSpec(
        icon: Icons.badge_outlined,
        label: 'CPF',
        value: BrFormat.cpf(widget.customer.cpf),
      ),
      _InfoSpec(
        icon: Icons.email_outlined,
        label: 'E-mail',
        value: widget.customer.email,
      ),
      ...widget.customer.phones.map(
        (phone) => _InfoSpec(
          icon: phone.isMain
              ? Icons.phone_android_outlined
              : Icons.phone_outlined,
          label: phone.name,
          value: BrFormat.phone(phone.number),
        ),
      ),
    ];

    final idInfo = info.take(2).toList();
    final phoneInfo = info.skip(2).toList();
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
      metrics: metrics,
      actions: actions,
    );
  }
}

class _InfoSpec {
  final IconData icon;
  final String label;
  final String value;

  const _InfoSpec({
    required this.icon,
    required this.label,
    required this.value,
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
  final VoidCallback onReset;

  const _HeaderActions({
    required this.isEditing,
    required this.onEdit,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (!isEditing)
          Semantics(
            identifier: 'proto.customerDevices.editCustomer',
            child: OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Editar cliente'),
            ),
          ),
        Semantics(
          identifier: 'proto.customerDevices.resetMock',
          child: OutlinedButton.icon(
            onPressed: onReset,
            icon: const Icon(Icons.restart_alt, size: 18),
            label: const Text('Reiniciar protótipo'),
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
  final String mainPhoneLabel;
  final TextEditingController mainPhoneController;
  final List<_SecondaryPhoneControllers> secondaryPhoneControllers;
  final VoidCallback onAddSecondaryPhone;
  final ValueChanged<int> onRemoveSecondaryPhone;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _CustomerEditForm({
    required this.formKey,
    required this.nameController,
    required this.cpfController,
    required this.emailController,
    required this.mainPhoneLabel,
    required this.mainPhoneController,
    required this.secondaryPhoneControllers,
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
            semanticsIdentifier: 'proto.customerDevices.editName',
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
                  semanticsIdentifier: 'proto.customerDevices.editCpf',
                  headerLabel: 'CPF *',
                  controller: cpfController,
                  inputFormatters: [CpfFormatter()],
                  validator: FormValidators.cpf,
                ),
              ),
              SizedBox(
                width: 280,
                child: CustomTextField(
                  semanticsIdentifier: 'proto.customerDevices.editEmail',
                  headerLabel: 'E-mail',
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  validator: FormValidators.optionalEmail,
                ),
              ),
              SizedBox(
                width: 230,
                child: CustomTextField(
                  semanticsIdentifier: 'proto.customerDevices.editMainPhone',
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
          Row(
            children: [
              const Expanded(
                child: Text('Telefones secundários', style: WsTextStyles.h5),
              ),
              Semantics(
                identifier: 'proto.customerDevices.addSecondaryPhone',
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
                          'proto.customerDevices.editSecondaryPhoneName.$index',
                      headerLabel: 'Nome / Rótulo',
                      hintText: 'Ex.: Almoxarifado, Recado...',
                      controller: entry.nameController,
                    ),
                  ),
                  Expanded(
                    child: CustomTextField(
                      semanticsIdentifier:
                          'proto.customerDevices.editSecondaryPhoneNumber.$index',
                      headerLabel: 'Número *',
                      hintText: '(11) 99999-9999',
                      controller: entry.numberController,
                      inputFormatters: [PhoneNumberFormatter()],
                      keyboardType: TextInputType.phone,
                      validator: FormValidators.mainPhone,
                    ),
                  ),
                  Semantics(
                    identifier:
                        'proto.customerDevices.removeSecondaryPhone.$index',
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
                identifier: 'proto.customerDevices.cancelEditCustomer',
                child: TextButton(
                  onPressed: onCancel,
                  child: const Text('Cancelar'),
                ),
              ),
              Semantics(
                identifier: 'proto.customerDevices.saveEditCustomer',
                child: FilledButton.icon(
                  onPressed: onSave,
                  icon: const Icon(Icons.check, size: 18),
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
  final List<_MetricSpec> metrics;
  final Widget actions;

  const _DefinitionListHeader({
    required this.name,
    required this.idInfo,
    required this.phoneInfo,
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
        ],
      ),
    );
  }
}

class _DefinitionColumn extends StatelessWidget {
  final String title;
  final List<_InfoSpec> items;

  const _DefinitionColumn({required this.title, required this.items});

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
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 150,
                child: Text(
                  i.label,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.body2.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
              ),
              Text(
                i.value,
                style: WsTextStyles.body2.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
      ],
    );
  }
}
