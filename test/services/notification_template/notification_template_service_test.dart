import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_key.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_update.dart';
import 'package:flutter_workshop_front/services/notification_template/notification_template_service.dart';

import '../../support/http/stub_http_client_adapter.dart';

Map<String, dynamic> _templateJson({
  String key = 'SERVICE_ORDER_CREATED',
  bool enabled = true,
}) => {
  'key': key,
  'body': 'Olá {cliente}, seu {aparelho} chegou!',
  'defaultBody': 'Olá {cliente}, recebemos seu {aparelho} (OS #{os}).',
  'enabled': enabled,
  'updatedAt': '2026-12-03T10:15:30',
};

ResponseBody _jsonResponse(Object? data, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('NotificationTemplateService', () {
    test('list lê GET /v1/notification-templates', () async {
      final adapter = StubHttpClientAdapter((_) async {
        return _jsonResponse([_templateJson()]);
      });
      final service = NotificationTemplateService(ApiClient(testDio(adapter)));

      final result = await service.list();

      expect(adapter.requests.single.method, 'GET');
      expect(adapter.requests.single.path, '/v1/notification-templates');
      expect(result, isA<Ok<List<NotificationTemplate>>>());
      final templates = (result as Ok<List<NotificationTemplate>>).value;
      expect(templates.single.key, 'SERVICE_ORDER_CREATED');
      expect(templates.single.enabled, isTrue);
    });

    test('find lê o template pela chave', () async {
      final adapter = StubHttpClientAdapter((_) async {
        return _jsonResponse(_templateJson(key: 'SERVICE_ORDER_READY'));
      });
      final service = NotificationTemplateService(ApiClient(testDio(adapter)));

      final result = await service.find(
        NotificationTemplateKey.serviceOrderReady.apiValue,
      );

      expect(adapter.requests.single.method, 'GET');
      expect(
        adapter.requests.single.path,
        '/v1/notification-templates/SERVICE_ORDER_READY',
      );
      final template = (result as Ok<NotificationTemplate>).value;
      expect(template.key, NotificationTemplateKey.serviceOrderReady.apiValue);
      expect(template.enabled, isTrue);
      expect(template.body, 'Olá {cliente}, seu {aparelho} chegou!');
    });

    test('devolve Err quando a API falha', () async {
      final adapter = StubHttpClientAdapter.json(status: 500, data: {});
      final service = NotificationTemplateService(ApiClient(testDio(adapter)));

      final result = await service.find(
        NotificationTemplateKey.serviceOrderReady.apiValue,
      );

      expect(result, isA<Err<NotificationTemplate>>());
    });

    test('update envia body, enabled e restoreDefault separadamente', () async {
      final adapter = StubHttpClientAdapter((options) async {
        final body = options.data as Map<String, dynamic>;
        return _jsonResponse({
          ..._templateJson(),
          if (body['body'] != null) 'body': body['body'],
          if (body['enabled'] != null) 'enabled': body['enabled'],
          if (body['restoreDefault'] == true)
            'body': 'Olá {cliente}, recebemos seu {aparelho} (OS #{os}).',
        });
      });
      final service = NotificationTemplateService(ApiClient(testDio(adapter)));

      await service.update(
        NotificationTemplateKey.serviceOrderCreated.apiValue,
        const NotificationTemplateUpdate(
          body: '  Texto novo  ',
          enabled: false,
        ),
      );
      await service.update(
        NotificationTemplateKey.serviceOrderCreated.apiValue,
        const NotificationTemplateUpdate.restoreDefault(),
      );

      expect(adapter.requests, hasLength(2));
      expect(adapter.requests.first.method, 'PUT');
      expect(
        adapter.requests.first.path,
        '/v1/notification-templates/SERVICE_ORDER_CREATED',
      );
      expect(adapter.requests.first.data, {
        'body': '  Texto novo  ',
        'enabled': false,
      });
      expect(adapter.requests.last.data, {'restoreDefault': true});
    });

    test('update classifica erro de validação da API', () async {
      final adapter = StubHttpClientAdapter((_) async {
        return _jsonResponse({
          'code': 'requisicao.invalida',
          'detail': 'O texto do template não pode ser vazio',
        }, status: 400);
      });
      final service = NotificationTemplateService(ApiClient(testDio(adapter)));

      final result = await service.update(
        NotificationTemplateKey.serviceOrderCreated.apiValue,
        const NotificationTemplateUpdate(body: '   '),
      );

      expect(result, isA<Err<NotificationTemplate>>());
      final failure = (result as Err<NotificationTemplate>).failure;
      expect(failure, isA<ValidationFailure>());
      expect(
        (failure as ValidationFailure).message,
        'O texto do template não pode ser vazio',
      );
      expect(failure.code, 'requisicao.invalida');
    });
  });
}
