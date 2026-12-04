import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/customer_device/input_customer_contact.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/contact_form_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/service_order/contact_visuals.dart';
import 'package:flutter_workshop_front/widgets/service_order/status_selector.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_action_button.dart';
import 'package:flutter_workshop_front/widgets/shared/ws_timeline.dart';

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

  /// "Marcar como enviado" de uma notificação automática com falha.
  final ValueChanged<int>? onMarkContactSent;

  /// Técnico da OS, pré-selecionado no registro de um novo contato.
  final String? initialTechnicianName;

  const ContactsTabSection({
    super.key,
    required this.orderId,
    required this.currentOrderStatus,
    required this.customerPhones,
    required this.contacts,
    required this.isClosed,
    required this.onAddContact,
    required this.onEditContact,
    this.onMarkContactSent,
    this.initialTechnicianName,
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
      initialTechnicianName: initialTechnicianName,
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
                identifier: 'orderDetails.addContact',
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
                  onMarkSent: onMarkContactSent,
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
  final ValueChanged<int>? onMarkSent;

  const _ContactsTimelineView({
    required this.contacts,
    required this.isClosed,
    required this.onEdit,
    this.onMarkSent,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return WsTimelineRow(
          date: contact.lastContact,
          dotColor: contact.hasMadeContact
              ? Colors.green.shade600
              : Colors.orange.shade700,
          isLast: index == contacts.length - 1,
          child: _ContactCard(
            contact: contact,
            isClosed: isClosed,
            onEdit: onEdit,
            onMarkSent: onMarkSent,
          ),
        );
      },
    );
  }
}

class _ContactCard extends StatelessWidget {
  final CustomerContact contact;
  final bool isClosed;
  final ValueChanged<CustomerContact> onEdit;
  final ValueChanged<int>? onMarkSent;

  const _ContactCard({
    required this.contact,
    required this.isClosed,
    required this.onEdit,
    this.onMarkSent,
  });

  @override
  Widget build(BuildContext context) {
    final conversation = (contact.conversation ?? '').trim();
    final conversationLabel = conversation.isEmpty
        ? 'Sem resumo registrado.'
        : conversation;

    return Container(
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
          // A data/hora agora fica à esquerda do trilho, fora do card.
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              _ChannelBadge(rawType: contact.type),
              _ContactStatusBadge(
                status: contact.hasMadeContact
                    ? ContactStatus.realizado
                    : ContactStatus.pendente,
              ),
              StatusPill(status: contact.deviceStatus, dense: true),
              if (contact.isDeliveryFailed)
                _DeliveryBadge.failed(contactId: contact.id)
              else if (contact.isAutomatedSent)
                _DeliveryBadge.automated(contactId: contact.id),
            ],
          ),
          // O texto da conversa precisa de um nó de semântica explícito: o card
          // da timeline não expõe `Text` puro na árvore de acessibilidade do
          // Flutter Web (só os Semantics identificados, como o apelido do
          // telefone). Sem ele, o Maestro não encontra o resumo do contato.
          Semantics(
            identifier: 'orderDetails.contact.conversation.${contact.id}',
            container: true,
            label: conversationLabel,
            excludeSemantics: true,
            child: Text(
              conversationLabel,
              style: const TextStyle(fontSize: 13, color: WsColors.textPrimary),
            ),
          ),
          _ContactMetaFooter(contact: contact),
          if (contact.isDeliveryFailed)
            _FailedDeliveryFallback(
              contact: contact,
              onMarkSent: isClosed ? null : onMarkSent,
            ),
          // A21: botão "Editar" no fim do card, alinhado à esquerda.
          if (!isClosed)
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                identifier: 'orderDetails.contact.edit.${contact.id}',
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
    );
  }
}

/// Chip de situação do envio automático: "Automático" (enviado) ou "Falha no
/// envio".
class _DeliveryBadge extends StatelessWidget {
  final String semanticsIdentifier;
  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;

  const _DeliveryBadge.automated({required int contactId})
    : semanticsIdentifier = 'orderDetails.contact.automatedBadge.$contactId',
      label = 'Automático',
      icon = Icons.smart_toy_outlined,
      background = const Color(0xFFE7F8EE),
      foreground = const Color(0xFF128C7E);

  const _DeliveryBadge.failed({required int contactId})
    : semanticsIdentifier = 'orderDetails.contact.failedBadge.$contactId',
      label = 'Falha no envio',
      icon = Icons.error_outline,
      background = const Color(0xFFFDECEC),
      foreground = const Color(0xFFC62828);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsIdentifier,
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: foreground.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Icon(icon, size: 13, color: foreground),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fallback manual de uma notificação automática que falhou: abre o `wa.me`
/// com a mensagem já preenchida e permite confirmar o envio feito à mão.
class _FailedDeliveryFallback extends StatelessWidget {
  final CustomerContact contact;
  final ValueChanged<int>? onMarkSent;

  const _FailedDeliveryFallback({required this.contact, this.onMarkSent});

  /// Confirma com o usuário antes de dar a notificação automática como enviada
  /// manualmente, para um toque acidental não esconder o alerta de falha.
  Future<void> _confirmMarkSent(BuildContext context) async {
    final markSent = onMarkSent;
    if (markSent == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => WsDialog(
        title: 'Marcar como enviado',
        subtitle: 'Confirma que a mensagem foi enviada pelo WhatsApp?',
        icon: Icons.done_all,
        tone: WsDialogTone.success,
        semanticsPrefix: 'orderDetails.contact.markSentDialog.${contact.id}',
        body: const Text(
          'O alerta de falha será removido e o contato passará a constar como '
          'enviado manualmente.',
          style: TextStyle(fontSize: 13, color: WsColors.textPrimary),
        ),
        secondaryAction: WsDialogAction(
          label: 'Cancelar',
          semanticsIdentifier:
              'orderDetails.contact.markSentDialog.${contact.id}.cancel',
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        primaryAction: WsDialogAction(
          label: 'Marcar como enviado',
          icon: Icons.done_all,
          semanticsIdentifier:
              'orderDetails.contact.markSentDialog.${contact.id}.confirm',
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
        onClose: () => Navigator.of(dialogContext).pop(false),
      ),
    );
    if (confirmed == true) markSent(contact.id);
  }

  @override
  Widget build(BuildContext context) {
    final phone = contact.phoneNumber ?? contact.phone ?? '';
    final markSent = onMarkSent;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        WhatsAppActionButton(
          phone: phone,
          message: contact.conversation,
          label: 'Enviar pelo WhatsApp',
          phoneLabel: contact.effectivePhoneLabel,
          semanticsIdentifier:
              'orderDetails.contact.sendWhatsApp.${contact.id}',
        ),
        if (markSent != null)
          Semantics(
            identifier: 'orderDetails.contact.markSent.${contact.id}',
            child: TextButton.icon(
              onPressed: () => _confirmMarkSent(context),
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
              icon: const Icon(Icons.done_all, size: 15),
              label: const Text('Marcar como enviado'),
            ),
          ),
      ],
    );
  }
}

class _ChannelBadge extends StatelessWidget {
  final String rawType;

  const _ChannelBadge({required this.rawType});

  @override
  Widget build(BuildContext context) {
    final (:icon, :label) = contactChannelVisual(rawType);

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
  final ContactStatus status;

  const _ContactStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: status.backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: status.borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(status.icon, size: 13, color: status.foregroundColor),
          Text(
            status.displayName,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: status.foregroundColor,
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
    final phoneLabel = contact.effectivePhoneLabel;
    final technicianName = contact.effectiveTechnicianName;

    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        if (technicianName != null)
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
                  'Contactante: ${technicianName.capitalizeAllWords}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: WsColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        if (formattedPhone.isNotEmpty) ...[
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
          if (phoneLabel.isNotEmpty)
            Semantics(
              identifier: 'orderDetails.contact.phoneLabel.${contact.id}',
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  const Icon(
                    Icons.sell_outlined,
                    size: 13,
                    color: WsColors.textSecondary,
                  ),
                  Text(
                    phoneLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      color: WsColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
