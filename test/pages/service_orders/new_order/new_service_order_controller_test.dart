import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_controller.dart';

import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_customer_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fixtures/service_order_fixture.dart';

void main() {
  group('NewServiceOrderController', () {
    test(
      'lookup pre-selects matched device and submits with Idempotency-Key',
      () async {
        String? capturedKey;
        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onSearchAccessories = (_, _) async =>
            const Ok(AccessoriesResult(results: [], suggestions: []));
        orderRepo.onOpen = (input, key) async {
          capturedKey = key;
          return Ok(
            buildServiceOrder(
              id: 2001,
              revision: input.revision,
              warnings: const ['warranty.expired'],
            ),
          );
        };

        final deviceRepo = FakeCustomerDeviceRepository();
        deviceRepo.onLookupCustomers = (_, _, _) async => Ok(
          buildPage([
            buildCustomerLookupItem(
              customerId: 10,
              matchedBy: CustomerLookupMatch.device,
              matchedCustomerDeviceId: 501,
            ),
          ]),
        );
        deviceRepo.onListByCustomer = (_) async =>
            Ok([buildCustomerDeviceSummary(id: 501)]);

        final controller = NewServiceOrderController(
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: deviceRepo,
          catalogRepository: FakeCatalogRepository(),
          customerRepository: FakeCustomerRepository(),
          idempotencyKeyGenerator: () => 'fixed-idem-key',
        );
        addTearDown(controller.dispose);

        final messages = <UiMessage>[];
        final sub = controller.messages.listen(messages.add);
        addTearDown(sub.cancel);

        await controller.lookup('AP-501');
        expect(controller.lookupResults.length, 1);

        await controller.selectCustomer(controller.lookupResults.first);
        expect(controller.selectedDevice?.id, 501);

        final created = await controller.submitForExistingDevice(
          customerDeviceId: 501,
          problem: 'Voltou sem imagem',
          revision: true,
        );

        expect(created?.id, 2001);
        expect(capturedKey, 'fixed-idem-key');
        expect(messages.single.text, contains('garantia de origem vencida'));
      },
    );
  });
}
