/// Atualização parcial de um template (`PUT /v1/notification-templates/{key}`).
///
/// A API aceita `body`, `enabled` ou `restoreDefault`; `body` e
/// `restoreDefault` são exclusivos entre si. Campos ausentes permanecem
/// inalterados.
class NotificationTemplateUpdate {
  const NotificationTemplateUpdate({
    this.body,
    this.enabled,
    this.restoreDefault,
  }) : assert(
         body == null || restoreDefault != true,
         'body e restoreDefault são exclusivos',
       );

  const NotificationTemplateUpdate.restoreDefault()
    : body = null,
      enabled = null,
      restoreDefault = true;

  final String? body;
  final bool? enabled;
  final bool? restoreDefault;

  Map<String, dynamic> toJson() {
    return {
      if (body != null) 'body': body,
      if (enabled != null) 'enabled': enabled,
      if (restoreDefault == true) 'restoreDefault': true,
    };
  }
}
