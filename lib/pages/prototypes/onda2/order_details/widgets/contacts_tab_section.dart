import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/dialogs/contact_form_dialog.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/status_selector.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';

/// Aba de Contatos em Timeline vertical limpa (versão definitiva aprovada),
/// preservando todas as funções reais e o bloqueio completo em OS encerrada.
class ContactsTabSection extends StatelessWidget {
  final int orderId;
  final StatusEnum currentOrderStatus;
  final List<CustomerPhones> customerPhones;
  final List<CustomerContact> contacts;
  final bool isClosed;
  final ValueChanged<ContactFormResult> onAddContact;
  final void Function(int contactId, ContactFormResult result) onEditContact;

  const ContactsTabSection({
    super.key,
    required this.orderId,
    required this.currentOrderStatus,
    required this.customerPhones,
    required this.contacts,
    required this.isClosed,
    required this.onAddContact,
    required this.onEditContact,
  });

  Future<void> _openDialog(
    BuildContext context, {
    CustomerContact? existing,
  }) async {
    if (isClosed) return;
    final result = await ContactFormDialog.show(
      context,
      orderId: orderId,
      currentOrderStatus: currentOrderStatus,
      customerPhones: customerPhones,
      existing: existing,
    );
    if (result == null) return;
    if (existing == null) {
      onAddContact(result);
    } else {
      onEditContact(existing.id, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              'Linha do tempo de contatos (${contacts.length})',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: WsColors.textSecondary,
              ),
            ),
            if (isClosed)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: WsColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: WsColors.border),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 14,
                      color: WsColors.textSecondary,
                    ),
                    Text(
                      'OS encerrada · Somente leitura',
                      style: TextStyle(
                        fontSize: 12,
                        color: WsColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              Semantics(
                identifier: 'proto.orderDetails.addContact',
                child: FilledButton.icon(
                  onPressed: () => _openDialog(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: WsColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Adicionar Contato'),
                ),
              ),
          ],
        ),
        Expanded(
          child: contacts.isEmpty
              ? const EmptyListWidget(
                  message: 'Não foram encontrados contatos para esta OS',
                )
              : _ContactsTimelineView(
                  contacts: contacts,
                  isClosed: isClosed,
                  onEdit: (c) => _openDialog(context, existing: c),
                ),
        ),
      ],
    );
  }
}

class _ContactsTimelineView extends StatelessWidget {
  final List<CustomerContact> contacts;
  final bool isClosed;
  final ValueChanged<CustomerContact> onEdit;

  const _ContactsTimelineView({
    required this.contacts,
    required this.isClosed,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        final isLast = index == contacts.length - 1;
        final dotColor = contact.hasMadeContact
            ? Colors.green.shade600
            : Colors.orange.shade700;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    const SizedBox(height: 6),
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: dotColor.withValues(alpha: 0.3),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: WsColors.border,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: WsColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: WsColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _ChannelBadge(rawType: contact.type),
                                _ContactStatusBadge(
                                  hasMadeContact: contact.hasMadeContact,
                                ),
                                StatusPill(
                                  status: contact.deviceStatus,
                                  dense: true,
                                ),
                              ],
                            ),
                            // A19 & A20: data com horário, exibida uma única vez no card.
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 4,
                              children: [
                                const Icon(
                                  Icons.schedule,
                                  size: 13,
                                  color: WsColors.textSecondary,
                                ),
                                Text(
                                  contact.lastContact.formatDateTime(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: WsColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Text(
                          (contact.conversation ?? '').isEmpty
                              ? 'Sem resumo registrado.'
                              : contact.conversation!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: WsColors.textPrimary,
                          ),
                        ),
                        _ContactMetaFooter(contact: contact),
                        // A21: botão "Editar" no fim do card, alinhado à esquerda.
                        if (!isClosed)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Semantics(
                              identifier:
                                  'proto.orderDetails.contact.edit.${contact.id}',
                              child: OutlinedButton.icon(
                                onPressed: () => onEdit(contact),
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                ),
                                icon: const Icon(Icons.edit_outlined, size: 15),
                                label: const Text('Editar'),
                              ),
                            ),
                          ),
                      ],
                    ),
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

class _ChannelBadge extends StatelessWidget {
  final String rawType;

  const _ChannelBadge({required this.rawType});

  @override
  Widget build(BuildContext context) {
    final lower = rawType.toLowerCase();
    final (
      IconData icon,
      String label,
    ) = lower.contains('lig') || lower.contains('tel')
        ? (Icons.phone_outlined, 'Ligação')
        : lower.contains('pessoal')
        ? (Icons.person_outline, 'Pessoalmente')
        : (Icons.chat_bubble_outline, rawType.capitalizeAllWords);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          Icon(icon, size: 14, color: WsColors.primary),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: WsColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactStatusBadge extends StatelessWidget {
  final bool hasMadeContact;

  const _ContactStatusBadge({required this.hasMadeContact});

  @override
  Widget build(BuildContext context) {
    final bg = hasMadeContact ? Colors.green.shade50 : Colors.orange.shade50;
    final border = hasMadeContact
        ? Colors.green.shade200
        : Colors.orange.shade200;
    final fg = hasMadeContact ? Colors.green.shade800 : Colors.orange.shade800;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(
            hasMadeContact ? Icons.check_circle_outline : Icons.schedule,
            size: 13,
            color: fg,
          ),
          Text(
            hasMadeContact ? 'Realizado' : 'Pendente',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactMetaFooter extends StatelessWidget {
  final CustomerContact contact;

  const _ContactMetaFooter({required this.contact});

  @override
  Widget build(BuildContext context) {
    final rawPhone = contact.phoneNumber ?? contact.phone ?? '';
    final formattedPhone = rawPhone.isEmpty ? '' : BrFormat.phone(rawPhone);

    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            const Icon(
              Icons.engineering_outlined,
              size: 13,
              color: WsColors.textSecondary,
            ),
            Flexible(
              child: Text(
                'Contactante: ${contact.technicianName.capitalizeAllWords}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: WsColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        if (formattedPhone.isNotEmpty)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              const Icon(
                Icons.phone_outlined,
                size: 13,
                color: WsColors.textSecondary,
              ),
              Text(
                formattedPhone,
                style: const TextStyle(
                  fontSize: 12,
                  color: WsColors.textSecondary,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
