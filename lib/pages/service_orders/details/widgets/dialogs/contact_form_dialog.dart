import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/customer_device/input_customer_contact.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_date_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/service_order/contact_visuals.dart';
import 'package:flutter_workshop_front/widgets/service_order/status_selector.dart';

/// Opção do seletor de telefone do contato: um telefone cadastrado do cliente
/// (com `id` para enviar `phoneId`) ou um número avulso de contato antigo.
class _PhoneChoice {
  final int? id;
  final String number;
  final String label;
  final bool isMain;

  const _PhoneChoice({
    this.id,
    required this.number,
    required this.label,
    this.isMain = false,
  });

  String get formattedNumber => BrFormat.phone(number);
}

class ContactFormResult {
  final String type;
  final String technicianName;
  final String? phone;

  /// Telefone cadastrado escolhido; a API grava o número e o apelido dele.
  final int? phoneId;
  final StatusEnum deviceStatus;
  final bool hasMadeContact;
  final DateTime lastContact;
  final String conversation;

  const ContactFormResult({
    required this.type,
    required this.technicianName,
    this.phone,
    this.phoneId,
    required this.deviceStatus,
    required this.hasMadeContact,
    required this.lastContact,
    required this.conversation,
  });
}

/// Modal refatorado de Adicionar / Editar Contato no padrão visual Onda 2,
/// preservando todos os campos reais (tipo, contactante, telefone, status do
/// aparelho, status do contato, data e conversa).
class ContactFormDialog extends StatefulWidget {
  final int orderId;
  final StatusEnum currentOrderStatus;
  final List<CustomerPhones> customerPhones;
  final CustomerContact? existing;
  final List<String> technicians;

  /// Pré-seleções do registro assistido (atalho de WhatsApp): canal, telefone
  /// clicado e data/hora do clique.
  final ContactType? initialContactType;
  final CustomerPhones? initialPhone;
  final DateTime? initialDate;

  /// Técnico da OS, pré-selecionado quando estiver na lista de técnicos.
  final String? initialTechnicianName;

  const ContactFormDialog({
    this.technicians = const [],
    super.key,
    required this.orderId,
    required this.currentOrderStatus,
    required this.customerPhones,
    this.existing,
    this.initialContactType,
    this.initialPhone,
    this.initialDate,
    this.initialTechnicianName,
  });

  static Future<ContactFormResult?> show(
    BuildContext context, {
    required int orderId,
    required StatusEnum currentOrderStatus,
    required List<CustomerPhones> customerPhones,
    CustomerContact? existing,
    List<String>? technicians,
    ContactType? initialContactType,
    CustomerPhones? initialPhone,
    DateTime? initialDate,
    String? initialTechnicianName,
  }) {
    final resolvedTechnicians =
        technicians ?? context.read<OrderDetailsCatalog>().technicians;
    return showDialog<ContactFormResult>(
      context: context,
      builder: (_) => ContactFormDialog(
        technicians: resolvedTechnicians,
        orderId: orderId,
        currentOrderStatus: currentOrderStatus,
        customerPhones: customerPhones,
        existing: existing,
        initialContactType: initialContactType,
        initialPhone: initialPhone,
        initialDate: initialDate,
        initialTechnicianName: initialTechnicianName,
      ),
    );
  }

  @override
  State<ContactFormDialog> createState() => _ContactFormDialogState();
}

class _ContactFormDialogState extends State<ContactFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _dateController;
  late final TextEditingController _conversationController;

  late ContactType _contactType;
  late String _technicianName;
  late List<_PhoneChoice> _phoneChoices;
  _PhoneChoice? _selectedPhone;
  late StatusEnum _deviceStatus;
  late ContactStatus _contactStatus;
  late DateTime _contactDate;

  bool get _isPersonally => _contactType == ContactType.pessoalmente;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _contactType =
        ContactType.tryParse(existing?.type) ??
        widget.initialContactType ??
        ContactType.mensagem;
    _technicianName = _initialTechnicianName(existing);
    _phoneChoices = _buildPhoneChoices();
    _selectedPhone = _initialPhoneChoice();
    _deviceStatus = existing?.deviceStatus ?? widget.currentOrderStatus;
    _contactStatus = (existing?.hasMadeContact ?? true)
        ? ContactStatus.realizado
        : ContactStatus.pendente;
    _contactDate =
        existing?.lastContact ?? widget.initialDate ?? DateTime.now();

    _dateController = TextEditingController(text: _contactDate.formatDate());
    _conversationController = TextEditingController(
      text: existing?.conversation ?? '',
    );
  }

  /// Técnico inicial: preserva o do contato em edição; senão usa o técnico da
  /// OS (registro assistido) quando ele está na lista e, por fim, o primeiro.
  String _initialTechnicianName(CustomerContact? existing) {
    final existingName = (existing?.technicianName ?? '').trim();
    if (existingName.isNotEmpty) return existingName;

    final preferred = (widget.initialTechnicianName ?? '').trim();
    if (preferred.isNotEmpty && widget.technicians.contains(preferred)) {
      return preferred;
    }
    return widget.technicians.isEmpty ? '' : widget.technicians.first;
  }

  /// Telefones do cliente com o apelido de cada um. O telefone do contato
  /// antigo entra como opção avulsa quando não está mais no cadastro, para a
  /// edição não perder o número registrado.
  List<_PhoneChoice> _buildPhoneChoices() {
    final choices = <_PhoneChoice>[];
    final seenNumbers = <String>{};
    for (final phone in widget.customerPhones) {
      final digits = BrFormat.digitsOnly(phone.number);
      if (digits.isEmpty || !seenNumbers.add(digits)) continue;
      choices.add(
        _PhoneChoice(
          id: phone.id,
          number: phone.number,
          label: phone.alias,
          isMain: phone.isMain,
        ),
      );
    }

    final existingNumber =
        widget.existing?.phoneNumber ?? widget.existing?.phone;
    if (existingNumber != null && existingNumber.trim().isNotEmpty) {
      final digits = BrFormat.digitsOnly(existingNumber);
      final registered = widget.customerPhones.any(
        (phone) => BrFormat.digitsOnly(phone.number) == digits,
      );
      if (!registered && seenNumbers.add(digits)) {
        final existingLabel = widget.existing?.effectivePhoneLabel ?? '';
        choices.insert(
          0,
          _PhoneChoice(
            number: existingNumber,
            label: existingLabel.isEmpty ? 'Telefone principal' : existingLabel,
            isMain: widget.existing?.mainPhone ?? true,
          ),
        );
      }
    }
    return choices;
  }

  _PhoneChoice? _initialPhoneChoice() {
    final preferred = widget.initialPhone;
    if (preferred != null) {
      final digits = BrFormat.digitsOnly(preferred.number);
      for (final choice in _phoneChoices) {
        if (choice.id == preferred.id ||
            BrFormat.digitsOnly(choice.number) == digits) {
          return choice;
        }
      }
      // Telefone pré-selecionado fora da lista atual (ex.: OS recarregada com
      // o cadastro alterado): entra como opção para continuar selecionável.
      final choice = _PhoneChoice(
        id: preferred.id,
        number: preferred.number,
        label: preferred.alias,
        isMain: preferred.isMain,
      );
      _phoneChoices.insert(0, choice);
      return choice;
    }

    final existingNumber =
        widget.existing?.phoneNumber ?? widget.existing?.phone;
    if (existingNumber != null && existingNumber.trim().isNotEmpty) {
      final digits = BrFormat.digitsOnly(existingNumber);
      for (final choice in _phoneChoices) {
        if (BrFormat.digitsOnly(choice.number) == digits) return choice;
      }
    }

    return _phoneChoices.firstWhereOrNull((choice) => choice.isMain) ??
        _phoneChoices.firstOrNull;
  }

  @override
  void dispose() {
    _dateController.dispose();
    _conversationController.dispose();
    super.dispose();
  }

  List<WsDropdownOption<ContactType>> get _contactTypeOptions => [
    for (final type in ContactType.values)
      WsDropdownOption<ContactType>(
        value: type,
        label: type.displayName,
        icon: type.icon,
        semanticsKey: type.name,
      ),
  ];

  /// Lista completa de status, inclusive os de encerramento: o contato guarda o
  /// status do aparelho no momento em que aconteceu e a API só o aplica se este
  /// for o contato mais recente da OS (`updateDeviceStatusIfLatestContact`),
  /// passando antes pelas regras de domínio de `changeStatus`.
  List<WsDropdownOption<StatusEnum>> get _deviceStatusOptions {
    return [
      for (final status in StatusEnum.selectableValues)
        _deviceStatusOption(status),
    ];
  }

  WsDropdownOption<StatusEnum> _deviceStatusOption(StatusEnum status) {
    return WsDropdownOption<StatusEnum>(
      value: status,
      label: status.displayName,
      icon: status.icon,
      iconColor: WsStatusBadge.colorsFor(status).foreground,
      description: status.description,
      semanticsKey: status.dbName,
    );
  }

  List<WsDropdownOption<ContactStatus>> get _contactStatusOptions => [
    for (final status in ContactStatus.values)
      WsDropdownOption<ContactStatus>(
        value: status,
        label: status.displayName,
        icon: status.icon,
        iconColor: status.hasMadeContact
            ? WsColors.successText
            : WsColors.warningText,
        semanticsKey: status.name,
      ),
  ];

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _formKey.currentState?.save();
    Navigator.of(context).pop(
      ContactFormResult(
        type: _contactType.displayName,
        technicianName: _technicianName,
        phone: _isPersonally ? null : _selectedPhone?.formattedNumber,
        phoneId: _isPersonally ? null : _selectedPhone?.id,
        deviceStatus: _deviceStatus,
        hasMadeContact: _contactStatus.hasMadeContact,
        lastContact: _contactDate,
        conversation: _conversationController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return WsDialog(
      title: isEdit ? 'Editar contato' : 'Registrar contato',
      subtitle:
          '${orderCodeLabel(widget.orderId)} · Histórico de comunicação com o cliente',
      icon: Icons.contact_phone_outlined,
      tone: WsDialogTone.primary,
      size: WsDialogSize.lg,
      semanticsPrefix: 'orderDetails.contactDialog',
      body: Form(
        key: _formKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 520;
            final leftFields = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                WsDropdownFormField<ContactType>(
                  semanticsIdentifier: 'orderDetails.contactDialog.type',
                  headerLabel: 'Tipo de contato',
                  value: _contactType,
                  items: _contactTypeOptions,
                  onChanged: (type) {
                    setState(() => _contactType = type);
                  },
                  validator: FormValidators.selected<ContactType>(
                    'Selecione um tipo de contato',
                  ),
                ),
                WsDropdownFormField<String>(
                  semanticsIdentifier: 'orderDetails.contactDialog.technician',
                  headerLabel: 'Contactante',
                  value: widget.technicians.contains(_technicianName)
                      ? _technicianName
                      : null,
                  hintText: 'Selecione um contactante',
                  items: [
                    for (final name in widget.technicians)
                      WsDropdownOption<String>(value: name, label: name),
                  ],
                  onChanged: (name) {
                    setState(() => _technicianName = name);
                  },
                  validator: FormValidators.selected<String>(
                    'Selecione um contactante',
                  ),
                ),
                WsDropdownFormField<_PhoneChoice>(
                  key: ValueKey(_isPersonally),
                  semanticsIdentifier: 'orderDetails.contactDialog.phone',
                  headerLabel: 'Telefone utilizado',
                  enabled: !_isPersonally,
                  value: _isPersonally ? null : _selectedPhone,
                  hintText: _isPersonally
                      ? 'Não aplicável (atendimento pessoal)'
                      : 'Selecione o telefone',
                  items: [
                    for (final choice in _phoneChoices)
                      WsDropdownOption<_PhoneChoice>(
                        value: choice,
                        label: choice.label,
                        description: choice.formattedNumber,
                        icon: choice.isMain
                            ? Icons.phone_android_outlined
                            : Icons.phone_outlined,
                        // Mantém o id estável por número usado pelos fluxos
                        // já existentes (`phone.(11) 99999-9999`).
                        semanticsKey: choice.formattedNumber,
                      ),
                  ],
                  onChanged: (phone) {
                    setState(() => _selectedPhone = phone);
                  },
                  validator: (v) {
                    if (_isPersonally) return null;
                    if (v == null) {
                      return 'Selecione um número de telefone';
                    }
                    return null;
                  },
                ),
              ],
            );

            final rightFields = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                WsDropdownFormField<StatusEnum>(
                  semanticsIdentifier:
                      'orderDetails.contactDialog.deviceStatus',
                  headerLabel: 'Status do aparelho',
                  value: _deviceStatus,
                  items: _deviceStatusOptions,
                  onChanged: (status) {
                    setState(() => _deviceStatus = status);
                  },
                  validator: FormValidators.selected<StatusEnum>(
                    'Selecione um status do aparelho',
                  ),
                ),
                WsDropdownFormField<ContactStatus>(
                  semanticsIdentifier:
                      'orderDetails.contactDialog.contactStatus',
                  headerLabel: 'Status do contato',
                  value: _contactStatus,
                  items: _contactStatusOptions,
                  onChanged: (status) {
                    setState(() => _contactStatus = status);
                  },
                  validator: FormValidators.selected<ContactStatus>(
                    'Selecione o status do contato',
                  ),
                ),
                CustomDateFormField(
                  semanticsIdentifier: 'orderDetails.contactDialog.date',
                  headerLabel: 'Data do contato',
                  dateController: _dateController,
                  onSelected: (date, _) => _contactDate = date,
                  onSave: (v) {
                    final parsed = BrFormat.tryParseDate(v);
                    if (parsed != null) {
                      // O campo mostra só o dia: preserva a hora já registrada
                      // (importante no registro assistido, que usa a hora do
                      // clique no atalho de WhatsApp).
                      _contactDate = DateTime(
                        parsed.year,
                        parsed.month,
                        parsed.day,
                        _contactDate.hour,
                        _contactDate.minute,
                        _contactDate.second,
                      );
                    }
                  },
                  validator: FormValidators.required('Data é obrigatória'),
                ),
              ],
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                if (isNarrow)
                  Column(spacing: 14, children: [leftFields, rightFields])
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 16,
                    children: [
                      Expanded(child: leftFields),
                      Expanded(child: rightFields),
                    ],
                  ),
                CustomTextField(
                  semanticsIdentifier:
                      'orderDetails.contactDialog.conversation',
                  headerLabel: 'Conversa / Resumo do atendimento',
                  hintText: 'Descreva o que foi alinhado com o cliente...',
                  controller: _conversationController,
                  maxLines: 3,
                  validator: FormValidators.required(
                    'Informe o resumo da conversa',
                  ),
                ),
              ],
            );
          },
        ),
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'orderDetails.contactDialog.cancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: WsDialogAction(
        label: isEdit ? 'Salvar alterações' : 'Registrar contato',
        icon: Icons.save_outlined,
        semanticsIdentifier: 'orderDetails.contactDialog.save',
        onPressed: _submit,
      ),
      onClose: () => Navigator.of(context).pop(),
    );
  }
}
