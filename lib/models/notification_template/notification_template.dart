import 'package:flutter_workshop_front/models/notification_template/notification_template_key.dart';

/// Template editável de uma mensagem automática enviada ao cliente.
class NotificationTemplate {
  const NotificationTemplate({
    required this.key,
    required this.body,
    required this.defaultBody,
    required this.enabled,
    this.updatedAt,
  });

  factory NotificationTemplate.fromJson(Map<String, dynamic> json) {
    final updatedAt = json['updatedAt'];

    return NotificationTemplate(
      key: json['key'] as String? ?? '',
      body: json['body'] as String? ?? '',
      defaultBody: json['defaultBody'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? true,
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
}
