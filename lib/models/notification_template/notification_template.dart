import 'package:flutter_workshop_front/core/format/br_format.dart';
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
/// `{valor}`, `{saldo}`, `{acessorios}`, `{defeito}`, `{laudo}`, `{garantia}`),
/// no mesmo formato que a API usa ao enviar — assim a prévia do modal mostra
/// exatamente a mensagem que o cliente recebe.
class NotificationTemplateVariables {
  const NotificationTemplateVariables({
    required this.customer,
    required this.order,
    required this.device,
    required this.amount,
    required this.balance,
    required this.accessories,
    required this.defect,
    required this.report,
    required this.warranty,
  });

  final String customer;
  final String order;
  final String device;
  final Money amount;
  final Money balance;
  final String accessories;
  final String defect;
  final String report;
  final String warranty;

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

  /// "a", "a e b" ou "a, b e c", como a API; vazio vira "nenhum acessório".
  /// Nomes repetidos (após trim) aparecem uma única vez, na ordem da primeira
  /// ocorrência — igual à API.
  static String formatAccessories(Iterable<String?> names) {
    final seen = <String>{};
    final cleaned = <String>[];
    for (final name in names) {
      if (name == null) continue;
      final trimmed = name.trim();
      if (trimmed.isEmpty) continue;
      if (seen.add(trimmed)) cleaned.add(trimmed);
    }
    if (cleaned.isEmpty) return 'nenhum acessório';
    if (cleaned.length == 1) return cleaned.single;
    if (cleaned.length == 2) return '${cleaned[0]} e ${cleaned[1]}';
    return '${cleaned.sublist(0, cleaned.length - 1).join(', ')} e ${cleaned.last}';
  }

  /// Texto do campo ou o padrão, como a API (ex.: "defeito não informado").
  static String orDefault(String? value, String fallback) {
    if (value == null || value.trim().isEmpty) return fallback;
    return value.trim();
  }

  /// `dd/MM/yyyy` como a API; `null` vira "sem garantia".
  static String formatWarranty(DateTime? warrantyUntil) {
    if (warrantyUntil == null) return 'sem garantia';
    return BrFormat.date(warrantyUntil);
  }

  Map<String, String> get values => {
    'cliente': customer,
    'os': order,
    'aparelho': device,
    'valor': formatAmount(amount),
    'saldo': formatAmount(balance),
    'acessorios': accessories,
    'defeito': defect,
    'laudo': report,
    'garantia': warranty,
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
