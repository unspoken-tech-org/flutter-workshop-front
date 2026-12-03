import 'package:dio/dio.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_update.dart';

class NotificationTemplateService {
  NotificationTemplateService(this._api);

  final ApiClient _api;

  static const basePath = '/v1/notification-templates';

  Future<Result<List<NotificationTemplate>>> list() {
    return _api.send(
      (dio) => dio.get<dynamic>(basePath),
      decode: (data) => parseList(data, NotificationTemplate.fromJson),
    );
  }

  Future<Result<NotificationTemplate>> find(String key) {
    return _api.send(
      (dio) => dio.get<dynamic>('$basePath/$key'),
      decode: (data) => NotificationTemplate.fromJson(asJsonMap(data)),
    );
  }

  Future<Result<NotificationTemplate>> update(
    String key,
    NotificationTemplateUpdate update,
  ) {
    return _api.send(
      (dio) => dio.put<dynamic>(
        '$basePath/$key',
        data: update.toJson(),
        options: Options(contentType: Headers.jsonContentType),
      ),
      decode: (data) => NotificationTemplate.fromJson(asJsonMap(data)),
    );
  }
}
