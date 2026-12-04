import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

class CustomerContact {
  final int id;
  final int deviceId;

  /// Técnico que registrou o contato. Contatos automáticos podem nascer sem
  /// técnico (OS criada sem técnico), então ambos os campos são opcionais.
  final int? technicianId;
  final String? technicianName;
  final String? phone;
  final String? phoneNumber;

  /// Apelido do telefone usado no contato (ex.: "Esposa", "Trabalho") ou
  /// "Telefone principal" quando a API não informa um apelido.
  final String? phoneLabel;

  /// `true` quando o telefone usado é o principal do cliente.
  final bool mainPhone;

  /// `true` quando o contato foi disparado automaticamente pela API
  /// (notificações de status).
  final bool automated;

  /// Situação do envio (`MANUAL`, `SENT`, `FAILED`).
  final String deliveryStatus;

  final String type;
  final bool hasMadeContact;
  final DateTime lastContact;
  final String? conversation;
  final StatusEnum deviceStatus;

  CustomerContact({
    required this.id,
    required this.deviceId,
    required this.technicianId,
    required this.technicianName,
    required this.phone,
    required this.phoneNumber,
    this.phoneLabel,
    this.mainPhone = true,
    this.automated = false,
    this.deliveryStatus = 'MANUAL',
    required this.type,
    required this.hasMadeContact,
    required this.lastContact,
    required this.conversation,
    required this.deviceStatus,
  });

  /// Notificação automática entregue à API do WhatsApp.
  bool get isAutomatedSent => automated && deliveryStatus == 'SENT';

  /// Notificação automática que falhou e precisa do envio manual.
  bool get isDeliveryFailed => deliveryStatus == 'FAILED';

  /// Rótulo exibido no card de contato.
  ///
  /// A API já devolve `phoneLabel` com o apelido do telefone; quando a resposta
  /// é de uma versão anterior (sem o campo) o contato cai no padrão
  /// "Telefone principal" — mesmo fallback usado pelo backend.
  String get effectivePhoneLabel {
    final label = (phoneLabel ?? '').trim();
    if (label.isNotEmpty) return label;
    return mainPhone ? 'Telefone principal' : '';
  }

  /// Nome do contactante exibido no card.
  ///
  /// Contatos automáticos podem vir sem técnico (notificação disparada por uma
  /// OS que nasceu sem técnico); nesse caso a origem é o próprio sistema.
  /// Contatos manuais sem técnico não exibem a linha do contactante.
  String? get effectiveTechnicianName {
    final name = (technicianName ?? '').trim();
    if (name.isNotEmpty) return name;
    return automated ? 'Sistema' : null;
  }

  factory CustomerContact.fromJson(Map<String, dynamic> json) {
    return CustomerContact(
      id: json['id'] as int,
      deviceId: json['deviceId'] as int,
      technicianId: (json['technicianId'] as num?)?.toInt(),
      technicianName: json['technicianName'] as String?,
      phone: json['phone'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      phoneLabel: json['phoneLabel'] as String?,
      mainPhone: json['mainPhone'] as bool? ?? true,
      automated: json['automated'] as bool? ?? false,
      deliveryStatus: json['deliveryStatus'] as String? ?? 'MANUAL',
      type: json['type'] as String,
      hasMadeContact: json['hasMadeContact'] as bool,
      lastContact: DateTime.parse(json['lastContact'] as String),
      conversation: json['conversation'] as String?,
      deviceStatus: StatusEnum.fromDbName(json['deviceStatus'] as String),
    );
  }
}
