import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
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

    test(
      'exposes load error on initial failure and clears it on retry',
      () async {
        final repo = FakeCustomerDeviceRepository();
        repo.onFindDuplicateCandidates = (_, _) async =>
            const Err(NetworkFailure());

        final controller = DuplicateMergeController(
          customerDeviceRepository: repo,
        );
        addTearDown(controller.dispose);

        await controller.loadInitial();
        expect(controller.hasLoadError, isTrue);
        expect(controller.groups, isEmpty);

        repo.onFindDuplicateCandidates = (_, _) async => Ok(
          buildPage(
            [buildDuplicateCandidateGroup()],
            totalElements: 1,
            last: true,
          ),
        );
        await controller.loadInitial();
        expect(controller.hasLoadError, isFalse);
        expect(controller.groups, hasLength(1));
      },
    );

    test('load more failure can be retried', () async {
      var calls = 0;
      final repo = FakeCustomerDeviceRepository();
      repo.onFindDuplicateCandidates = (page, size) async {
        calls++;
        if (page == 0) {
          return Ok(
            buildPage(
              [buildDuplicateCandidateGroup()],
              totalElements: 2,
              last: false,
            ),
          );
        }
        if (calls == 2) return const Err(NetworkFailure());
        return Ok(
          buildPage(
            [buildDuplicateCandidateGroup(customerId: 11)],
            page: 1,
            totalElements: 2,
            last: true,
          ),
        );
      };

      final controller = DuplicateMergeController(
        customerDeviceRepository: repo,
      );
      addTearDown(controller.dispose);

      await controller.loadInitial();
      await controller.loadMore();
      expect(controller.loadMoreFailed, isTrue);
      expect(controller.groups, hasLength(1));

      await controller.retryLoadMore();
      expect(controller.loadMoreFailed, isFalse);
      expect(controller.groups, hasLength(2));
      expect(controller.hasMore, isFalse);
    });
  });
}
