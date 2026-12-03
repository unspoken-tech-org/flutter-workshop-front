import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_key.dart';

/// Template editável de uma mensagem automática enviada ao cliente.
///
/// Fonte única usada pela tela de Configurações → Mensagens (edição e
/// toggle) e pelos fluxos automáticos de Nova OS e transição para `PRONTO`
/// (prévia renderizada com os dados reais da OS).
class NotificationTemplate {
  const NotificationTemplate({
    required this.key,
    required this.body,
    this.defaultBody = '',
    required this.enabled,
    this.updatedAt,
  });

  factory NotificationTemplate.fromJson(Map<String, dynamic> json) {
    final updatedAt = json['updatedAt'];

    return NotificationTemplate(
      key: json['key'] as String? ?? '',
      body: json['body'] as String? ?? '',
      defaultBody: json['defaultBody'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? false,
      updatedAt: updatedAt is String ? DateTime.tryParse(updatedAt) : null,
    );
  }

  final String key;
  final String body;
  final String defaultBody;
  final bool enabled;
  final DateTime? updatedAt;

  /// Limite aceito pela API para o texto do template.
  static const int maxBodyLength = 1000;

  NotificationTemplateKey? get type =>
      NotificationTemplateKey.fromApiValue(key);

  String get title => type?.title ?? key;

  String get description => type?.description ?? '';

  /// Ordem de apresentação das chaves conhecidas; desconhecidas vão para o
  /// fim, em ordem alfabética da chave.
  int get sortOrder => type?.index ?? NotificationTemplateKey.values.length;

  /// Texto com os `{placeholders}` substituídos pelos dados da OS.
  String render(NotificationTemplateVariables variables) =>
      variables.applyTo(body);
}

/// Valores dos placeholders suportados (`{cliente}`, `{os}`, `{aparelho}`,
/// `{valor}`, `{saldo}`), no mesmo formato que a API usa ao enviar — assim a
/// prévia do modal mostra exatamente a mensagem que o cliente recebe.
class NotificationTemplateVariables {
  const NotificationTemplateVariables({
    required this.customer,
    required this.order,
    required this.device,
    required this.amount,
    required this.balance,
  });

  final String customer;
  final String order;
  final String device;
  final Money amount;
  final Money balance;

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
      value.toBrCurrency.replaceAll('\u00A0', ' ');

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
