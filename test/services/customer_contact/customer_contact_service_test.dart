import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/services/customer_contact/customer_contact_service.dart';

import '../../support/http/stub_http_client_adapter.dart';

void main() {
  group('CustomerContactService.markSent', () {
    test('confirma o envio manual em /mark-sent', () async {
      final adapter = StubHttpClientAdapter.json(data: {'id': 9});
      final service = CustomerContactService(ApiClient(testDio(adapter)));

      final result = await service.markSent(9);

      expect(result, isA<Ok<void>>());
      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/v1/customer-contacts/9/mark-sent');
    });
  });
}
