import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_controller.dart';

import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fixtures/service_order_fixture.dart';

void main() {
  group('ServiceOrdersListController', () {
    test(
      'loads initial page, appends next page, and sets loadMoreFailed on error',
      () async {
        var callCount = 0;
        final repo = FakeServiceOrderRepository()
          ..onList = (query) async {
            callCount++;
            if (query.page == 0) {
              return Ok(
                buildPage(
                  [buildServiceOrderSummary(id: 1)],
                  page: 0,
                  totalElements: 2,
                  last: false,
                ),
              );
            }
            if (callCount == 2) {
              return const Err(NetworkFailure());
            }
            return Ok(
              buildPage(
                [buildServiceOrderSummary(id: 2)],
                page: 1,
                totalElements: 2,
                last: true,
              ),
            );
          };

        final controller = ServiceOrdersListController(
          serviceOrderRepository: repo,
        );
        addTearDown(controller.dispose);

        await controller.loadInitial();
        expect(controller.items.length, 1);
        expect(controller.hasMore, isTrue);

        await controller.loadMore();
        expect(controller.loadMoreFailed, isTrue);
        expect(controller.items.length, 1);

        await controller.retryLoadMore();
        expect(controller.loadMoreFailed, isFalse);
        expect(controller.items.length, 2);
        expect(controller.hasMore, isFalse);
      },
    );

    test('toggleStatus and updateSearch reset to page 0', () async {
      final capturedPages = <int>[];
      final repo = FakeServiceOrderRepository()
        ..onList = (query) async {
          capturedPages.add(query.page);
          return Ok(buildPage([]));
        };

      final controller = ServiceOrdersListController(
        serviceOrderRepository: repo,
      );
      addTearDown(controller.dispose);

      await controller.toggleStatus(StatusEnum.inProgress);
      await controller.updateSearch('AP-501');

      expect(controller.query.status, [StatusEnum.inProgress]);
      expect(controller.query.q, 'AP-501');
      expect(capturedPages, [0, 0]);
    });

    test('refresh mantém OS na tela e não liga o loader inicial', () async {
      var calls = 0;
      final gate = Completer<Result<Page<ServiceOrderSummary>>>();
      final repo = FakeServiceOrderRepository()
        ..onList = (query) {
          calls++;
          if (calls == 1) {
            return Future.value(
              Ok(buildPage([buildServiceOrderSummary(id: 1)])),
            );
          }
          return gate.future;
        };

      final controller = ServiceOrdersListController(
        serviceOrderRepository: repo,
      );
      addTearDown(controller.dispose);
      await controller.loadInitial();
      expect(controller.items.single.id, 1);

      final refreshing = controller.refresh();

      expect(controller.isLoadingInitial, isFalse);
      expect(controller.items.single.id, 1);

      gate.complete(Ok(buildPage([buildServiceOrderSummary(id: 2)])));
      await refreshing;

      expect(controller.isLoadingInitial, isFalse);
      expect(controller.items.single.id, 2);
    });
  });
}
