import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_contact.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/models/customer_device/input_customer_contact.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/contact_form_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_action_button.dart';
import 'package:flutter_workshop_front/widgets/shared/ws_timeline.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Aba de Contatos em timeline vertical, preservando todas as funções reais
/// e o bloqueio completo em OS encerrada.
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

  /// Layout compacto do mobile: cards em largura total, com a data no topo
  /// do card em vez da coluna de data da timeline do desktop.
  final bool compact;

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
    this.compact = false,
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
      spacing: 16,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              'Linha do tempo de contatos (${contacts.length})',
              style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
            ),
            if (isClosed)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: WsColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(WsRadius.sm),
                  border: Border.all(color: WsColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    const Icon(
                      Symbols.lock,
                      size: 14,
                      color: WsColors.textMuted,
                    ),
                    Flexible(
                      child: Text(
                        'OS encerrada · Somente leitura',
                        style: WsTextStyles.labelMd.copyWith(
                          fontWeight: FontWeight.w500,
                          color: WsColors.textSecondary,
                        ),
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
                    foregroundColor: WsColors.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: WsTextStyles.bodySm.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ).touchSafe(context),
                  icon: const Icon(Symbols.add, size: 16),
                  label: const Text('Adicionar Contato'),
                ),
              ),
          ],
        ),
        if (contacts.isEmpty)
          const EmptyListWidget(
            message: 'Não foram encontrados contatos para esta OS',
          )
        else if (compact)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              for (final contact in contacts)
                _ContactCard(
                  contact: contact,
                  isClosed: isClosed,
                  onEdit: (c) => _openDialog(context, existing: c),
                  onMarkSent: onMarkContactSent,
                  showDate: true,
                ),
            ],
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < contacts.length; i++)
                Builder(
                  builder: (context) {
                    final contact = contacts[i];
                    return WsTimelineRow(
                      date: contact.lastContact,
                      dotColor: _contactDotColor(contact),
                      isLast: i == contacts.length - 1,
                      child: _ContactCard(
                        contact: contact,
                        isClosed: isClosed,
                        onEdit: (c) => _openDialog(context, existing: c),
                        onMarkSent: onMarkContactSent,
                      ),
                    );
                  },
                ),
            ],
          ),
      ],
    );
  }
}

Color _contactDotColor(CustomerContact contact) {
  if (contact.isDeliveryFailed) return WsColors.danger;
  if (contact.hasMadeContact) return WsColors.success;
  return WsStatusBadge.colorsFor(
    StatusEnum.notApproved,
  ).foreground; // laranja de pendência
}

class _ContactCard extends StatelessWidget {
  final CustomerContact contact;
  final bool isClosed;
  final ValueChanged<CustomerContact> onEdit;
  final ValueChanged<int>? onMarkSent;
  final bool showDate;

  const _ContactCard({
    required this.contact,
    required this.isClosed,
    required this.onEdit,
    this.onMarkSent,
    this.showDate = false,
  });

  String _shortDateTime(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)} '
        '${two(value.hour)}:${two(value.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final conversation = (contact.conversation ?? '').trim();
    final conversationLabel = conversation.isEmpty
        ? 'Sem resumo registrado.'
        : conversation;
    final badges = <Widget>[
      _ChannelBadge(rawType: contact.type),
      if (contact.deviceStatus != StatusEnum.unknown)
        WsStatusBadge(
          status: contact.deviceStatus,
          fontSize: 12,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        ),
      _ContactStatusBadge(
        status: contact.hasMadeContact
            ? ContactStatus.realizado
            : ContactStatus.pendente,
      ),
      if (contact.isDeliveryFailed)
        _DeliveryBadge.failed(contactId: contact.id)
      else if (contact.isAutomatedSent)
        _DeliveryBadge.automated(contactId: contact.id),
    ];

    return Semantics(
      identifier: 'orderDetails.contact.card.${contact.id}',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: WsColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(WsRadius.md),
          border: Border.all(color: WsColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            if (showDate)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: badges,
                  ),
                  Text(
                    _shortDateTime(contact.lastContact),
                    style: WsTextStyles.labelMd.copyWith(
                      fontFamily: WsFonts.mono,
                      fontWeight: FontWeight.w500,
                      color: WsColors.textMuted,
                    ),
                  ),
                ],
              )
            else
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: badges,
              ),
            // O texto da conversa precisa de um nó de semântica explícito: o
            // card da timeline não expõe `Text` puro na árvore de
            // acessibilidade do Flutter Web (só os Semantics identificados,
            // como o apelido do telefone). Sem ele, o Maestro não encontra o
            // resumo do contato.
            Semantics(
              identifier: 'orderDetails.contact.conversation.${contact.id}',
              container: true,
              label: conversationLabel,
              excludeSemantics: true,
              child: Text(
                conversationLabel,
                style: WsTextStyles.bodyMd.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
            ),
            _ContactMetaFooter(contact: contact),
            if (contact.isDeliveryFailed)
              _FailedDeliveryFallback(
                contact: contact,
                onMarkSent: isClosed ? null : onMarkSent,
              ),
            if (!isClosed)
              Align(
                alignment: Alignment.centerRight,
                child: Semantics(
                  identifier: 'orderDetails.contact.edit.${contact.id}',
                  child: OutlinedButton.icon(
                    onPressed: () => onEdit(contact),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: WsColors.textPrimary,
                      backgroundColor: WsColors.surface,
                      side: const BorderSide(color: WsColors.border),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: WsTextStyles.labelMd.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ).touchSafe(context),
                    icon: const Icon(
                      Symbols.edit,
                      size: 14,
                      color: WsColors.primary,
                    ),
                    label: const Text('Editar'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Chip de situação do envio automático: "Automático" (enviado) ou "Falha no
/// envio".
class _DeliveryBadge extends StatelessWidget {
  final String semanticsIdentifier;
  final String label;
  final IconData? icon;
  final Color background;
  final Color foreground;
  final Color border;

  const _DeliveryBadge.automated({required int contactId})
    : semanticsIdentifier = 'orderDetails.contact.automatedBadge.$contactId',
      label = 'Automático',
      icon = null,
      background = WsColors.surface,
      foreground = WsColors.textSecondary,
      border = WsColors.border;

  const _DeliveryBadge.failed({required int contactId})
    : semanticsIdentifier = 'orderDetails.contact.failedBadge.$contactId',
      label = 'Falha no envio',
      icon = Symbols.error_outline,
      background = WsColors.dangerTint,
      foreground = WsColors.danger,
      border = WsColors.dangerBorder;

  @override
  Widget build(BuildContext context) {
    final badgeIcon = icon;
    return Semantics(
      identifier: semanticsIdentifier,
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(WsRadius.pill),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            if (badgeIcon != null) Icon(badgeIcon, size: 13, color: foreground),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: WsTextStyles.labelMd.copyWith(color: foreground),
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
        body: Text(
          'O alerta de falha será removido e o contato passará a constar como '
          'enviado manualmente.',
          style: WsTextStyles.bodySmall.copyWith(color: WsColors.textPrimary),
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
            child: OutlinedButton.icon(
              onPressed: () => _confirmMarkSent(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: WsColors.textPrimary,
                backgroundColor: WsColors.surface,
                side: const BorderSide(color: WsColors.border),
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: WsTextStyles.labelMd.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ).touchSafe(context),
              icon: const Icon(
                Symbols.check,
                size: 14,
                color: WsColors.success,
              ),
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
    final lower = rawType.toLowerCase();
    final isPersonal = lower.contains('pessoal');
    final isCall = lower.contains('lig') || lower.contains('tel');
    final String label;
    final IconData icon;
    if (isPersonal) {
      label = 'Pessoalmente';
      icon = Symbols.storefront;
    } else if (isCall) {
      label = 'Ligação';
      icon = Symbols.call;
    } else {
      final normalized = rawType.trim().toLowerCase();
      label =
          normalized.isEmpty ||
              normalized.contains('whats') ||
              normalized.contains('mensag') ||
              normalized.contains('chat')
          ? 'Mensagem'
          : rawType.capitalizeAllWords;
      icon = Symbols.chat;
    }
    final foreground = isPersonal || isCall
        ? WsColors.textPrimary
        : WsColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: isPersonal || isCall ? WsColors.surface : WsColors.primaryTint,
        borderRadius: BorderRadius.circular(WsRadius.pill),
        border: isPersonal || isCall
            ? Border.all(color: WsColors.border)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          Icon(
            icon,
            size: 13,
            color: isPersonal || isCall ? WsColors.textMuted : foreground,
          ),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.labelMd.copyWith(color: foreground),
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
    final realized = status == ContactStatus.realizado;
    final background = realized
        ? WsColors.successTint
        : WsStatusBadge.colorsFor(StatusEnum.notApproved).background;
    final foreground = realized
        ? WsColors.success
        : WsStatusBadge.colorsFor(StatusEnum.notApproved).foreground;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.pill),
      ),
      child: Text(
        status.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: WsTextStyles.labelMd.copyWith(color: foreground),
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
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (technicianName != null)
          Text(
            'Contactante: ${technicianName.capitalizeAllWords}',
            overflow: TextOverflow.ellipsis,
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
        if (formattedPhone.isNotEmpty)
          Text(
            formattedPhone,
            style: WsTextStyles.bodySm.copyWith(
              fontFamily: WsFonts.mono,
              fontWeight: FontWeight.w500,
              color: WsColors.textSecondary,
            ),
          ),
        if (formattedPhone.isNotEmpty && phoneLabel.isNotEmpty)
          Semantics(
            identifier: 'orderDetails.contact.phoneLabel.${contact.id}',
            child: Text(
              phoneLabel,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
            ),
          ),
      ],
    );
  }
}
