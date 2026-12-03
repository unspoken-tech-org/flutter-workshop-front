/// Chaves estáveis dos templates de notificação entregues pela API.
///
/// A ordem dos valores é a ordem de apresentação na tela de Configurações.
enum NotificationTemplateKey {
  serviceOrderCreated(
    'SERVICE_ORDER_CREATED',
    'Nova OS criada',
    'Enviada quando uma ordem de serviço é aberta.',
  ),
  serviceOrderReady(
    'SERVICE_ORDER_READY',
    'Aparelho pronto',
    'Enviada quando o aparelho fica pronto para retirada.',
  );

  const NotificationTemplateKey(this.apiValue, this.title, this.description);

  /// Valor aceito pela API (`GET/PUT /v1/notification-templates/{key}`).
  final String apiValue;

  /// Nome exibido na tela.
  final String title;

  /// Texto de apoio exibido abaixo do nome.
  final String description;

  static NotificationTemplateKey? fromApiValue(String value) {
    final normalized = value.trim().toUpperCase();
    for (final key in values) {
      if (key.apiValue == normalized) return key;
    }
    return null;
  }
}
