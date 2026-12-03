import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/notification/notification_template.dart';

class NotificationTemplateService {
  NotificationTemplateService(this._api);

  final ApiClient _api;

  Future<Result<NotificationTemplate>> find(String key) {
    return _api.send(
      (dio) => dio.get<dynamic>('/v1/notification-templates/$key'),
      decode: (data) => NotificationTemplate.fromJson(asJsonMap(data)),
    );
  }
}
