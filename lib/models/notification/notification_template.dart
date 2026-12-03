import 'package:flutter_workshop_front/core/money/money.dart';

/// Chaves estáveis dos templates de notificação automática da API.
abstract final class NotificationTemplateKeys {
  /// Confirmação enviada ao abrir uma OS.
  static const String serviceOrderCreated = 'SERVICE_ORDER_CREATED';

  /// Aviso enviado quando a OS passa para `PRONTO`.
  static const String serviceOrderReady = 'SERVICE_ORDER_READY';
}

/// Template editável de mensagem automática (`GET /v1/notification-templates`).
class NotificationTemplate {
  final String key;
  final String body;
  final String? defaultBody;

  /// Quando `false`, o app não oferece nem dispara o envio automático.
  final bool enabled;

  const NotificationTemplate({
    required this.key,
    required this.body,
    this.defaultBody,
    required this.enabled,
  });

  factory NotificationTemplate.fromJson(Map<String, dynamic> json) {
    return NotificationTemplate(
      key: json['key'] as String,
      body: json['body'] as String? ?? '',
      defaultBody: json['defaultBody'] as String?,
      enabled: json['enabled'] as bool? ?? false,
    );
  }

  /// Texto com os `{placeholders}` substituídos pelos dados da OS.
  String render(NotificationTemplateVariables variables) =>
      variables.applyTo(body);
}

/// Valores dos placeholders suportados (`{cliente}`, `{os}`, `{aparelho}`,
/// `{valor}`, `{saldo}`), no mesmo formato que a API usa ao enviar — assim a
/// prévia do modal mostra exatamente a mensagem que o cliente recebe.
class NotificationTemplateVariables {
  final String customer;
  final String order;
  final String device;
  final Money amount;
  final Money balance;

  const NotificationTemplateVariables({
    required this.customer,
    required this.order,
    required this.device,
    required this.amount,
    required this.balance,
  });

  /// Monta a descrição do aparelho como a API: tipo, marca e modelo não vazios.
  static String describeDevice(String? type, String? brand, String? model) {
    final description = [type, brand, model]
        .where((value) => value != null && value.trim().isNotEmpty)
        .map((value) => value!.trim())
        .join(' ');
    return description.isEmpty ? 'aparelho' : description;
  }

  /// `R$ 1.234,56` com espaço comum, igual ao texto montado pela API.
  static String formatAmount(Money value) =>
      value.toBrCurrency.replaceAll(' ', ' ');

  Map<String, String> get values => {
    'cliente': customer,
    'os': order,
    'aparelho': device,
    'valor': formatAmount(amount),
    'saldo': formatAmount(balance),
  };

  /// Placeholders desconhecidos ficam intactos (mesma regra da API): um erro
  /// de digitação aparece na mensagem em vez de sumir.
  String applyTo(String body) {
    var rendered = body;
    values.forEach((key, value) {
      rendered = rendered.replaceAll('{$key}', value);
    });
    return rendered;
  }
}
