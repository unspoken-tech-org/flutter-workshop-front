import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_phones.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';

/// Opção "Telefone principal" usada quando os telefones do cliente ainda não
/// foram carregados: a API envia para o principal quando `notifyPhoneId` falta.
const int notifyMainPhoneSentinel = 0;

/// Telefone pré-selecionado para a notificação: o principal, ou o primeiro.
int? defaultNotifyPhoneId(List<CustomerPhones> phones) {
  if (phones.isEmpty) return null;
  final main = phones.where((p) => p.isMain).firstOrNull ?? phones.first;
  return main.id;
}

/// Checkbox "Enviar ... por WhatsApp" com o seletor do telefone do cliente.
///
/// Compartilhado pela Nova OS (`SERVICE_ORDER_CREATED`) e pelo modal de
/// transição para `PRONTO` (`SERVICE_ORDER_READY`). Os ids semânticos são
/// `<semanticsPrefix>.notifyCustomer` e `<semanticsPrefix>.notifyPhone`.
class NotifyCustomerControls extends StatelessWidget {
  final String semanticsPrefix;
  final String title;
  final String? subtitle;
  final bool notify;
  final ValueChanged<bool> onNotifyChanged;
  final List<CustomerPhones> phones;

  /// Telefone escolhido; `null` representa o telefone principal.
  final int? selectedPhoneId;
  final ValueChanged<int?> onPhoneChanged;

  const NotifyCustomerControls({
    super.key,
    required this.semanticsPrefix,
    required this.title,
    this.subtitle,
    required this.notify,
    required this.onNotifyChanged,
    required this.phones,
    required this.selectedPhoneId,
    required this.onPhoneChanged,
  });

  static String phoneLabel(CustomerPhones phone) {
    final alias = phone.alias;
    return '$alias · ${phone.formattedNumber}';
  }

  @override
  Widget build(BuildContext context) {
    final options = phones.isEmpty
        ? const [
            WsDropdownOption<int>(
              value: notifyMainPhoneSentinel,
              label: 'Telefone principal',
              semanticsKey: 'main',
            ),
          ]
        : [
            for (final phone in phones)
              WsDropdownOption<int>(
                value: phone.id,
                label: phoneLabel(phone),
                semanticsKey: '${phone.id}',
              ),
          ];
    final selected = phones.isEmpty
        ? notifyMainPhoneSentinel
        : (selectedPhoneId ?? defaultNotifyPhoneId(phones));

    // `Material` (não um `DecoratedBox`) para o `CheckboxListTile` pintar o
    // fundo e o splash corretamente.
    return Material(
      color: WsColors.surfaceSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: WsColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Semantics(
              identifier: '$semanticsPrefix.notifyCustomer',
              child: CheckboxListTile(
                value: notify,
                onChanged: (value) => onNotifyChanged(value ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
                secondary: const Icon(
                  Icons.chat_bubble_outline,
                  color: Color(0xFF25D366),
                ),
                title: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: subtitle == null ? null : Text(subtitle!),
              ),
            ),
            if (notify)
              WsDropdownFormField<int>(
                semanticsIdentifier: '$semanticsPrefix.notifyPhone',
                headerLabel: 'Telefone que recebe a mensagem',
                value: selected,
                items: options,
                onChanged: (value) => onPhoneChanged(
                  value == notifyMainPhoneSentinel ? null : value,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
