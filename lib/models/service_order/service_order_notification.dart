/// Campos opcionais de notificação ao cliente enviados junto com a mudança de
/// status da OS (`PATCH /v1/service-orders/{id}/status`).
class StatusChangeNotification {
  /// `true` dispara a mensagem automática; `false` registra a recusa.
  final bool notifyCustomer;

  /// Telefone escolhido; `null` usa o telefone principal do cliente.
  final int? notifyPhoneId;

  /// Texto editado só para este envio; `null` usa o template.
  final String? customMessage;

  const StatusChangeNotification({
    required this.notifyCustomer,
    this.notifyPhoneId,
    this.customMessage,
  });

  Map<String, dynamic> toJson() {
    final message = customMessage?.trim();
    return {
      'notifyCustomer': notifyCustomer,
      if (notifyCustomer && notifyPhoneId != null)
        'notifyPhoneId': notifyPhoneId,
      if (notifyCustomer && message != null && message.isNotEmpty)
        'customMessage': message,
    };
  }
}
