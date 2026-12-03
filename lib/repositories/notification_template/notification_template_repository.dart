import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_update.dart';
import 'package:flutter_workshop_front/services/notification_template/notification_template_service.dart';

/// Repositório das mensagens automáticas editáveis em Configurações.
class NotificationTemplateRepository {
  NotificationTemplateRepository({
    required NotificationTemplateService notificationTemplateService,
  }) : _service = notificationTemplateService;

  final NotificationTemplateService _service;

  Future<Result<List<NotificationTemplate>>> list() => _service.list();

  Future<Result<NotificationTemplate>> find(String key) => _service.find(key);

  Future<Result<NotificationTemplate>> update(
    String key,
    NotificationTemplateUpdate update,
  ) => _service.update(key, update);
}
