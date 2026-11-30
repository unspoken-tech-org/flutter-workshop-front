import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/duplicate_merge_controller.dart';

import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fixtures/service_order_fixture.dart';

void main() {
  group('DuplicateMergeController', () {
    test('loads duplicate groups and reloads after merge', () async {
      var listCalls = 0;
      final repo = FakeCustomerDeviceRepository();
      repo.onFindDuplicateCandidates = (page, size) async {
        listCalls++;
        return Ok(
          buildPage(
            listCalls == 1 ? [buildDuplicateCandidateGroup()] : [],
            page: page,
            size: size,
            totalElements: listCalls == 1 ? 1 : 0,
            last: true,
          ),
        );
      };
      repo.onMerge = (targetId, input) async =>
          Ok(buildCustomerDeviceDetail(id: targetId));

      final controller = DuplicateMergeController(
        customerDeviceRepository: repo,
      );
      addTearDown(controller.dispose);

      await controller.loadInitial();
      expect(controller.groups.length, 1);

      final merged = await controller.merge(targetId: 501, sourceIds: [502]);
      expect(merged, isTrue);
      expect(controller.groups, isEmpty);
    });
  });
}
