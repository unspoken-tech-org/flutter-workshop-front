import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/notification/notification_template.dart';
import 'package:flutter_workshop_front/services/notification_template/notification_template_service.dart';

import '../../support/http/stub_http_client_adapter.dart';

void main() {
  group('NotificationTemplateService.find', () {
    test('consulta o template pela chave', () async {
      final adapter = StubHttpClientAdapter.json(
        data: {
          'key': 'SERVICE_ORDER_CREATED',
          'body': 'Olá {cliente}',
          'defaultBody': 'Olá {cliente}',
          'enabled': true,
          'updatedAt': '2026-12-03T10:15:30',
        },
      );
      final service = NotificationTemplateService(ApiClient(testDio(adapter)));

      final result = await service.find(
        NotificationTemplateKeys.serviceOrderCreated,
      );

      expect(
        adapter.requests.single.path,
        '/v1/notification-templates/SERVICE_ORDER_CREATED',
      );
      final template = (result as Ok<NotificationTemplate>).value;
      expect(template.enabled, isTrue);
      expect(template.body, 'Olá {cliente}');
    });

    test('devolve Err quando a API falha', () async {
      final adapter = StubHttpClientAdapter.json(status: 500, data: {});
      final service = NotificationTemplateService(ApiClient(testDio(adapter)));

      final result = await service.find(
        NotificationTemplateKeys.serviceOrderReady,
      );

      expect(result, isA<Err<NotificationTemplate>>());
    });
  });
}
