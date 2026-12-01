import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/models/customer_device/input_customer_contact.dart';

/// Ícone e rótulo de um tipo de contato, compartilhados entre os badges de
/// leitura da timeline e o dropdown do diálogo de contato.
///
/// [label] só é usado quando o tipo bruto não é reconhecido; os tipos
/// conhecidos recebem o mesmo texto de [ContactType.displayName].
typedef ContactChannelVisual = ({IconData icon, String label});

/// Traduz o tipo bruto de um contato (`CustomerContact.type`, vindo da API)
/// no canal correspondente: "lig"/"tel" -> ligação, "pessoal" -> atendimento
/// pessoal e qualquer outro -> mensagem, com o texto capitalizado.
ContactChannelVisual contactChannelVisual(String rawType) {
  final lower = rawType.toLowerCase();
  if (lower.contains('lig') || lower.contains('tel')) {
    return (icon: Icons.phone_outlined, label: 'Ligação');
  }
  if (lower.contains('pessoal')) {
    return (icon: Icons.person_outline, label: 'Pessoalmente');
  }
  return (icon: Icons.chat_bubble_outline, label: rawType.capitalizeAllWords);
}

/// Ícone de cada tipo de contato no formulário, igual ao badge de leitura.
extension ContactTypeVisuals on ContactType {
  IconData get icon => contactChannelVisual(displayName).icon;
}

/// Ícone e cores de cada status do contato (`Realizado`/`Pendente`), usados
/// no badge da timeline e no dropdown do diálogo.
extension ContactStatusVisuals on ContactStatus {
  bool get hasMadeContact => this == ContactStatus.realizado;

  IconData get icon =>
      hasMadeContact ? Icons.check_circle_outline : Icons.schedule;

  Color get backgroundColor =>
      hasMadeContact ? Colors.green.shade50 : Colors.orange.shade50;

  Color get borderColor =>
      hasMadeContact ? Colors.green.shade200 : Colors.orange.shade200;

  Color get foregroundColor =>
      hasMadeContact ? Colors.green.shade800 : Colors.orange.shade800;
}
