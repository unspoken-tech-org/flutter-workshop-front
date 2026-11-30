import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/services/customer_device/customer_device_service.dart';

import '../../support/http/stub_http_client_adapter.dart';

void main() {
  group('CustomerDeviceService', () {
    test('lookupCustomers parses matchedBy and matched IDs', () async {
      final adapter = StubHttpClientAdapter.json(
        data: {
          'content': [
            {
              'customerId': 10,
              'name': 'Maria',
              'cpf': '12345678901',
              'primaryPhone': '11999990000',
              'matchedBy': 'DEVICE',
              'matchedCustomerDeviceId': 501,
              'matchedServiceOrderId': null,
            },
          ],
          'last': true,
          'totalPages': 1,
          'totalElements': 1,
          'size': 20,
          'number': 0,
        },
      );
      final service = CustomerDeviceService(ApiClient(testDio(adapter)));

      final res = await service.lookupCustomers(query: 'AP-501');
      expect(res, isA<Ok<Page<CustomerLookupItem>>>());
      final page = (res as Ok<Page<CustomerLookupItem>>).value;
      expect(page.content.length, 1);
      expect(page.content.first.matchedBy, CustomerLookupMatch.device);
      expect(page.content.first.matchedCustomerDeviceId, 501);
    });

    test('merge sends sourceIds to /v1/customer-devices/{id}/merge', () async {
      final adapter = StubHttpClientAdapter.json(
        data: {
          'id': 501,
          'code': 'AP-501',
          'customerId': 10,
          'customerName': 'Maria',
          'typeId': 1,
          'typeName': 'TV',
          'brandId': 2,
          'brandName': 'Samsung',
          'modelId': 3,
          'modelName': 'UN50',
          'colors': <dynamic>[],
          'disposed': false,
          'hasOpenOrder': false,
          'duplicateCandidateIds': <dynamic>[],
          'orders': <dynamic>[],
        },
      );
      final service = CustomerDeviceService(ApiClient(testDio(adapter)));

      final res = await service.merge(
        501,
        const MergeCustomerDevicesInput(sourceIds: [502, 503]),
      );

      expect(res, isA<Ok<dynamic>>());
      expect(adapter.requests.single.path, '/v1/customer-devices/501/merge');
      expect(adapter.requests.single.data, {
        'sourceIds': [502, 503],
      });
    });
  });
}
