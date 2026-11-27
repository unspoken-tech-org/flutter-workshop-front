import 'package:flutter/material.dart';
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Ficha do Cliente', style: WsTextStyles.h1),
                    if (!_isEditing) ...[
                      const SizedBox(height: 8),
                      Text(widget.customer.name, style: WsTextStyles.h2),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!_isEditing)
                    Semantics(
                      identifier: 'proto.customerDevices.editCustomer',
                      child: OutlinedButton.icon(
                        onPressed: _startEditing,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Editar cliente'),
                      ),
                    ),
                  Semantics(
                    identifier: 'proto.customerDevices.resetMock',
                    child: OutlinedButton.icon(
                      onPressed: widget.onResetMock,
                      icon: const Icon(Icons.restart_alt, size: 18),
                      label: const Text('Reiniciar protótipo'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isEditing)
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
            )
          else
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                _HeaderInfoItem(
                  icon: Icons.badge_outlined,
                  label: 'CPF',
                  value: BrFormat.cpf(widget.customer.cpf),
                ),
                _HeaderInfoItem(
                  icon: Icons.email_outlined,
                  label: 'E-mail',
                  value: widget.customer.email,
                ),
                ...widget.customer.phones.map(
                  (phone) => _HeaderInfoItem(
                    icon: phone.isMain
                        ? Icons.phone_android_outlined
                        : Icons.phone_outlined,
                    label: phone.name,
                    value: BrFormat.phone(phone.number),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _SummaryCounterChip(
                icon: Icons.devices_other_outlined,
                label: 'Aparelhos físicos',
                value: '${widget.physicalDeviceCount}',
                // Colors.indigo 500/700 == WsColors.primary/primaryDark.
                color: Colors.indigo,
              ),
              _SummaryCounterChip(
                icon: Icons.receipt_long_outlined,
                label: 'Total de OS',
                value: '${widget.totalOrdersCount}',
                color: Colors.teal,
              ),
            ],
          ),
        ],
      ),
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

class _HeaderInfoItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _HeaderInfoItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: Colors.black54),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: WsTextStyles.caption.copyWith(color: Colors.black54),
            ),
            Text(
              value,
              style: WsTextStyles.body2.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryCounterChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final MaterialColor color;

  const _SummaryCounterChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color.shade700),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: WsTextStyles.body2.copyWith(color: color.shade900),
          ),
          Text(value, style: WsTextStyles.h4.copyWith(color: color.shade900)),
        ],
      ),
    );
  }
}
