import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_update.dart';

const serviceOrderCreatedBody =
    'Olá {cliente}, recebemos seu {aparelho} (OS #{os}). '
    'Assim que houver novidade, avisaremos por aqui!';

const serviceOrderReadyBody =
    'Olá {cliente}, seu {aparelho} (OS #{os}) está pronto para retirada! '
    'Valor: {valor}.';

NotificationTemplate buildNotificationTemplate({
  String key = 'SERVICE_ORDER_CREATED',
  String? body,
  String? defaultBody,
  bool enabled = true,
  DateTime? updatedAt,
}) {
  final fallbackBody = key == 'SERVICE_ORDER_READY'
      ? serviceOrderReadyBody
      : serviceOrderCreatedBody;

  return NotificationTemplate(
    key: key,
    body: body ?? fallbackBody,
    defaultBody: defaultBody ?? fallbackBody,
    enabled: enabled,
    updatedAt: updatedAt ?? DateTime(2026, 12, 3, 10, 15),
  );
}

List<NotificationTemplate> buildNotificationTemplates() {
  return [
    buildNotificationTemplate(),
    buildNotificationTemplate(
      key: 'SERVICE_ORDER_READY',
      body: serviceOrderReadyBody,
      defaultBody: serviceOrderReadyBody,
    ),
  ];
}

/// Simula o template devolvido pela API depois de aplicar [update].
NotificationTemplate applyNotificationTemplateUpdate(
  NotificationTemplate template,
  NotificationTemplateUpdate update,
) {
  return NotificationTemplate(
    key: template.key,
    body: update.restoreDefault == true
        ? template.defaultBody
        : update.body?.trim() ?? template.body,
    defaultBody: template.defaultBody,
    enabled: update.enabled ?? template.enabled,
    updatedAt: template.updatedAt,
  );
}
