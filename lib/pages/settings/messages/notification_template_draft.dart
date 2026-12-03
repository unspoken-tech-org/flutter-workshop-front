import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';

/// Rascunho editável de um template na tela de Configurações → Mensagens.
///
/// O [template] guarda o último estado confirmado pela API; [body] e [enabled]
/// são o que está na tela. Assim a UI sabe quando há alterações pendentes e
/// consegue reverter uma falha sem recarregar a lista.
class NotificationTemplateDraft {
  NotificationTemplateDraft(this.template)
    : body = template.body,
      enabled = template.enabled;

  NotificationTemplate template;
  String body;
  bool enabled;

  String get key => template.key;

  String get title => template.title;

  String get description => template.description;

  String get defaultBody => template.defaultBody;

  bool get isBodyDirty => body.trim() != template.body.trim();

  bool get isEnabledDirty => enabled != template.enabled;

  bool get isDirty => isBodyDirty || isEnabledDirty;

  bool get isDefaultBody => body.trim() == template.defaultBody.trim();

  /// Aplica o estado devolvido pela API (salvar, alternar ou restaurar).
  void apply(NotificationTemplate updated) {
    template = updated;
    body = updated.body;
    enabled = updated.enabled;
  }
}
