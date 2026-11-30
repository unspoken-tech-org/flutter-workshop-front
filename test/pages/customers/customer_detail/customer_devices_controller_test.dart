import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_devices_controller.dart';

import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fixtures/service_order_fixture.dart';

void main() {
  group('CustomerDevicesController', () {
    test('loads devices, counts duplicates, and merges', () async {
      final repo = FakeCustomerDeviceRepository();
      repo.onListByCustomer = (_) async => Ok([
        buildCustomerDeviceSummary(id: 501, duplicateCandidateIds: [502]),
        buildCustomerDeviceSummary(id: 502, duplicateCandidateIds: [501]),
      ]);
      repo.onMerge = (targetId, input) async {
        expect(targetId, 501);
        expect(input.sourceIds, [502]);
        return Ok(buildCustomerDeviceDetail(id: 501));
      };

      final controller = CustomerDevicesController(
        customerId: 10,
        customerDeviceRepository: repo,
      );
      addTearDown(controller.dispose);

      await controller.load();
      expect(controller.devices.length, 2);
      expect(controller.duplicateDevicesCount, 2);

      final merged = await controller.mergeDevices(
        targetId: 501,
        sourceIds: [502],
      );
      expect(merged, isTrue);
    });

    test('updateDevice sends only UpdateCustomerDeviceInput fields', () async {
      UpdateCustomerDeviceInput? captured;
      final repo = FakeCustomerDeviceRepository();
      repo.onUpdate = (_, input) async {
        captured = input;
        return Ok(buildCustomerDeviceDetail(id: 501));
      };
      repo.onListByCustomer = (_) async => const Ok([]);

      final controller = CustomerDevicesController(
        customerId: 10,
        customerDeviceRepository: repo,
      );
      addTearDown(controller.dispose);

      final ok = await controller.updateDevice(
        501,
        const UpdateCustomerDeviceInput(label: 'TV quarto'),
      );
      expect(ok, isTrue);
      expect(captured?.toJson(), {'label': 'TV quarto'});
    });
  });
}
