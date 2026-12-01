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
import 'package:flutter_workshop_front/widgets/form_fields/custom_date_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/service_order/contact_visuals.dart';
import 'package:flutter_workshop_front/widgets/service_order/status_selector.dart';

class ContactFormResult {
  final String type;
  final String technicianName;
  final String? phone;
  final StatusEnum deviceStatus;
  final bool hasMadeContact;
  final DateTime lastContact;
  final String conversation;

  const ContactFormResult({
    required this.type,
    required this.technicianName,
    this.phone,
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

  const ContactFormDialog({
    this.technicians = const [],
    super.key,
    required this.orderId,
    required this.currentOrderStatus,
    required this.customerPhones,
    this.existing,
  });

  static Future<ContactFormResult?> show(
    BuildContext context, {
    required int orderId,
    required StatusEnum currentOrderStatus,
    required List<CustomerPhones> customerPhones,
    CustomerContact? existing,
  }) {
    final technicians = context.read<OrderDetailsCatalog>().technicians;
    return showDialog<ContactFormResult>(
      context: context,
      builder: (_) => ContactFormDialog(
        technicians: technicians,
        orderId: orderId,
        currentOrderStatus: currentOrderStatus,
        customerPhones: customerPhones,
        existing: existing,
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
  String? _phone;
  late StatusEnum _deviceStatus;
  late ContactStatus _contactStatus;
  late DateTime _contactDate;

  bool get _isPersonally => _contactType == ContactType.pessoalmente;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _contactType = ContactType.tryParse(existing?.type) ?? ContactType.mensagem;
    _technicianName =
        existing?.technicianName ??
        (widget.technicians.isEmpty ? '' : widget.technicians.first);
    final rawPhone =
        existing?.phoneNumber ??
        existing?.phone ??
        widget.customerPhones.firstOrNull?.number;
    _phone = rawPhone != null && rawPhone.isNotEmpty
        ? BrFormat.phone(rawPhone)
        : null;
    _deviceStatus = existing?.deviceStatus ?? widget.currentOrderStatus;
    _contactStatus = (existing?.hasMadeContact ?? true)
        ? ContactStatus.realizado
        : ContactStatus.pendente;
    _contactDate = existing?.lastContact ?? DateTime.now();

    _dateController = TextEditingController(text: _contactDate.formatDate());
    _conversationController = TextEditingController(
      text: existing?.conversation ?? '',
    );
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
    final (_, _, textColor) = status.colors;
    return WsDropdownOption<StatusEnum>(
      value: status,
      label: status.displayName,
      icon: status.icon,
      iconColor: textColor,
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
        iconColor: status.foregroundColor,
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
        phone: _isPersonally ? null : _phone,
        deviceStatus: _deviceStatus,
        hasMadeContact: _contactStatus.hasMadeContact,
        lastContact: _contactDate,
        conversation: _conversationController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isEdit = widget.existing != null;
    final formattedPhones = widget.customerPhones
        .map((p) => BrFormat.phone(p.number))
        .where((p) => p.isNotEmpty)
        .toSet()
        .toList();
    if (_phone != null &&
        _phone!.isNotEmpty &&
        !formattedPhones.contains(_phone)) {
      formattedPhones.insert(0, _phone!);
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: WsColors.surface,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width < 680 ? width : 660),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 14,
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: WsColors.primaryTint,
                      foregroundColor: WsColors.primary,
                      child: Icon(Icons.contact_phone_outlined, size: 22),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(
                            isEdit ? 'Editar contato' : 'Registrar contato',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            'OS #${widget.orderId} · Histórico de comunicação com o cliente',
                            style: const TextStyle(
                              color: WsColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      identifier: 'orderDetails.contactDialog.close',
                      child: IconButton(
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 520;
                      final leftFields = Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 14,
                        children: [
                          WsDropdownFormField<ContactType>(
                            semanticsIdentifier:
                                'orderDetails.contactDialog.type',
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
                            semanticsIdentifier:
                                'orderDetails.contactDialog.technician',
                            headerLabel: 'Contactante',
                            value: widget.technicians.contains(_technicianName)
                                ? _technicianName
                                : null,
                            hintText: 'Selecione um contactante',
                            items: [
                              for (final name in widget.technicians)
                                WsDropdownOption<String>(
                                  value: name,
                                  label: name,
                                ),
                            ],
                            onChanged: (name) {
                              setState(() => _technicianName = name);
                            },
                            validator: FormValidators.selected<String>(
                              'Selecione um contactante',
                            ),
                          ),
                          WsDropdownFormField<String>(
                            key: ValueKey(_isPersonally),
                            semanticsIdentifier:
                                'orderDetails.contactDialog.phone',
                            headerLabel: 'Número de telefone',
                            enabled: !_isPersonally,
                            value: _isPersonally ? null : _phone,
                            hintText: _isPersonally
                                ? 'Não aplicável (atendimento pessoal)'
                                : 'Selecione o telefone',
                            items: [
                              for (final phone in formattedPhones)
                                WsDropdownOption<String>(
                                  value: phone,
                                  label: phone,
                                ),
                            ],
                            onChanged: (phone) {
                              setState(() => _phone = phone);
                            },
                            validator: (v) {
                              if (_isPersonally) return null;
                              if (v == null || v.isEmpty) {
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
                            semanticsIdentifier:
                                'orderDetails.contactDialog.date',
                            headerLabel: 'Data do contato',
                            dateController: _dateController,
                            onSelected: (date, _) => _contactDate = date,
                            onSave: (v) {
                              final parsed = BrFormat.tryParseDate(v);
                              if (parsed != null) _contactDate = parsed;
                            },
                            validator: FormValidators.required(
                              'Data é obrigatória',
                            ),
                          ),
                        ],
                      );

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 16,
                        children: [
                          if (isNarrow)
                            Column(
                              spacing: 14,
                              children: [leftFields, rightFields],
                            )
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
                            hintText:
                                'Descreva o que foi alinhado com o cliente...',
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
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    Semantics(
                      identifier: 'orderDetails.contactDialog.cancel',
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    Semantics(
                      identifier: 'orderDetails.contactDialog.save',
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: WsColors.primary,
                          minimumSize: const Size(148, 40),
                        ),
                        onPressed: _submit,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: Text(
                          isEdit ? 'Salvar alterações' : 'Registrar contato',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
