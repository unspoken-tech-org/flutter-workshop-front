import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/models/new_order_view_data.dart';

import '../../../../support/fixtures/service_order_fixture.dart';

void main() {
  group('newOrderCustomerFrom', () {
    test('carries the customer notes from the lookup to step 1', () {
      final customer = newOrderCustomerFrom(
        buildCustomerLookupItem(notes: 'Só retira à tarde'),
      );

      expect(customer.notes, 'Só retira à tarde');
    });

    test('keeps notes null when the customer has none', () {
      final customer = newOrderCustomerFrom(buildCustomerLookupItem());

      expect(customer.notes, isNull);
    });
  });

  group('newOrderDeviceFrom', () {
    test('carrega os ids do catálogo para clonar com seleção real', () {
      final device = newOrderDeviceFrom(
        buildCustomerDeviceSummary(typeId: 11, brandId: 22, modelId: 33),
      );

      expect(device.typeId, 11);
      expect(device.brandId, 22);
      expect(device.modelId, 33);
    });
  });
}
