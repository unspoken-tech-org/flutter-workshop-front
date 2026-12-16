import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_controller.dart';

import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fixtures/service_order_fixture.dart';
import '../../../support/ui_message_recorder.dart';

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

    for (final newestFirst in [true, false]) {
      test(
        'busca A depois B durante a carga vence B (${newestFirst ? 'B termina primeiro' : 'A termina primeiro'})',
        () async {
          final requests = <String?>[];
          final pending =
              <String, Completer<Result<Page<ServiceOrderSummary>>>>{
                'A': Completer(),
                'B': Completer(),
              };
          final repo = FakeServiceOrderRepository()
            ..onList = (query) {
              requests.add(query.q);
              return pending[query.q]!.future;
            };
          final controller = ServiceOrdersListController(
            serviceOrderRepository: repo,
          );
          addTearDown(controller.dispose);
          final messages = recordMessages(controller);

          final first = controller.updateSearch('A');
          final second = controller.updateSearch('B');
          expect(requests, ['A', 'B']);

          final aPage = Ok(
            buildPage(
              [buildServiceOrderSummary(id: 1, customerName: 'A')],
              totalElements: 10,
              last: true,
            ),
          );
          final bPage = Ok(
            buildPage(
              [buildServiceOrderSummary(id: 2, customerName: 'B')],
              totalElements: 1,
              last: true,
            ),
          );

          if (newestFirst) {
            pending['B']!.complete(bPage);
            await second;
            pending['A']!.complete(aPage);
            await first;
          } else {
            pending['A']!.complete(aPage);
            await first;
            expect(controller.items, isEmpty);
            expect(controller.totalElements, 0);
            expect(controller.isLoadingInitial, isTrue);
            pending['B']!.complete(bPage);
            await second;
          }

          expect(controller.items.single.id, 2);
          expect(controller.totalElements, 1);
          expect(controller.query.q, 'B');
          expect(controller.isLoadingInitial, isFalse);
          expect(controller.hasLoadError, isFalse);
          expect(messages, isEmpty);
        },
      );
    }

    for (final newestFirst in [true, false]) {
      test(
        'falha da busca superada não emite mensagem nem estado de erro (${newestFirst ? 'B termina primeiro' : 'A termina primeiro'})',
        () async {
          final pending =
              <String, Completer<Result<Page<ServiceOrderSummary>>>>{
                'A': Completer(),
                'B': Completer(),
              };
          final repo = FakeServiceOrderRepository()
            ..onList = (query) => pending[query.q]!.future;
          final controller = ServiceOrdersListController(
            serviceOrderRepository: repo,
          );
          addTearDown(controller.dispose);
          final messages = recordMessages(controller);

          final first = controller.updateSearch('A');
          final second = controller.updateSearch('B');
          final bPage = Ok(
            buildPage(
              [buildServiceOrderSummary(id: 2, customerName: 'B')],
              totalElements: 1,
              last: true,
            ),
          );

          if (newestFirst) {
            pending['B']!.complete(bPage);
            await second;
            pending['A']!.complete(const Err(NetworkFailure()));
            await first;
          } else {
            pending['A']!.complete(const Err(NetworkFailure()));
            await first;
            expect(messages, isEmpty);
            expect(controller.hasLoadError, isFalse);
            expect(controller.isLoadingInitial, isTrue);
            pending['B']!.complete(bPage);
            await second;
          }

          expect(controller.items.single.id, 2);
          expect(controller.hasLoadError, isFalse);
          expect(controller.query.q, 'B');
          expect(messages, isEmpty);
        },
      );
    }

    test(
      'trocar ordenação durante a carga mantém pedido, lista e pílula alinhados',
      () async {
        final requests = <ServiceOrderQuery>[];
        final pending = <Completer<Result<Page<ServiceOrderSummary>>>>[];
        final repo = FakeServiceOrderRepository()
          ..onList = (query) {
            requests.add(query);
            final completer = Completer<Result<Page<ServiceOrderSummary>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = ServiceOrdersListController(
          serviceOrderRepository: repo,
        );
        addTearDown(controller.dispose);

        final first = controller.loadInitial();
        final second = controller.toggleSort(
          ServiceOrderSortField.customerName,
        );
        expect(requests.map((q) => q.sort), ['entryDate,desc', 'name,asc']);

        pending[1].complete(
          Ok(
            buildPage(
              [buildServiceOrderSummary(id: 2, customerName: 'B')],
              totalElements: 1,
              last: true,
            ),
          ),
        );
        await second;
        pending[0].complete(
          Ok(
            buildPage(
              [buildServiceOrderSummary(id: 1, customerName: 'A')],
              totalElements: 10,
              last: true,
            ),
          ),
        );
        await first;

        expect(controller.sortField, ServiceOrderSortField.customerName);
        expect(controller.sortDesc, isFalse);
        expect(controller.query.sort, 'name,asc');
        expect(requests.last.sort, 'name,asc');
        expect(controller.items.single.id, 2);
      },
    );

    test('aplicar filtros durante a carga mantém os filtros novos', () async {
      final requests = <ServiceOrderQuery>[];
      final pending = <Completer<Result<Page<ServiceOrderSummary>>>>[];
      final repo = FakeServiceOrderRepository()
        ..onList = (query) {
          requests.add(query);
          final completer = Completer<Result<Page<ServiceOrderSummary>>>();
          pending.add(completer);
          return completer.future;
        };
      final controller = ServiceOrdersListController(
        serviceOrderRepository: repo,
      );
      addTearDown(controller.dispose);

      final first = controller.loadInitial();
      final second = controller.applyFilters(
        const ServiceOrderQuery(status: [StatusEnum.ready], urgency: true),
      );
      expect(requests[1].status, [StatusEnum.ready]);
      expect(requests[1].urgency, isTrue);

      pending[1].complete(
        Ok(
          buildPage(
            [buildServiceOrderSummary(id: 2)],
            totalElements: 1,
            last: true,
          ),
        ),
      );
      await second;
      pending[0].complete(
        Ok(
          buildPage(
            [buildServiceOrderSummary(id: 1)],
            totalElements: 9,
            last: true,
          ),
        ),
      );
      await first;

      expect(controller.query.status, [StatusEnum.ready]);
      expect(controller.query.urgency, isTrue);
      expect(controller.totalElements, 1);
      expect(controller.items.single.id, 2);
    });

    test('limpar filtros durante a carga mantém os filtros limpos', () async {
      final requests = <ServiceOrderQuery>[];
      final pending = <Completer<Result<Page<ServiceOrderSummary>>>>[];
      final repo = FakeServiceOrderRepository()
        ..onList = (query) {
          requests.add(query);
          final completer = Completer<Result<Page<ServiceOrderSummary>>>();
          pending.add(completer);
          return completer.future;
        };
      final controller = ServiceOrdersListController(
        serviceOrderRepository: repo,
        initialQuery: const ServiceOrderQuery(
          size: 12,
          status: [StatusEnum.ready],
          urgency: true,
        ),
      );
      addTearDown(controller.dispose);

      final first = controller.loadInitial();
      expect(requests[0].status, [StatusEnum.ready]);
      final second = controller.clearFilters();
      expect(requests[1].status, isEmpty);
      expect(requests[1].urgency, isNull);

      pending[1].complete(
        Ok(
          buildPage(
            [buildServiceOrderSummary(id: 2)],
            totalElements: 1,
            last: true,
          ),
        ),
      );
      await second;
      pending[0].complete(
        Ok(
          buildPage(
            [buildServiceOrderSummary(id: 1)],
            totalElements: 9,
            last: true,
          ),
        ),
      );
      await first;

      expect(controller.query.status, isEmpty);
      expect(controller.query.urgency, isNull);
      expect(controller.totalElements, 1);
      expect(controller.items.single.id, 2);
    });

    test(
      'busca durante loadMore mostra loader inicial e descarta a página antiga',
      () async {
        final requests = <ServiceOrderQuery>[];
        final pending = <Completer<Result<Page<ServiceOrderSummary>>>>[];
        final repo = FakeServiceOrderRepository()
          ..onList = (query) {
            requests.add(query);
            final completer = Completer<Result<Page<ServiceOrderSummary>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = ServiceOrdersListController(
          serviceOrderRepository: repo,
        );
        addTearDown(controller.dispose);

        final initial = controller.loadInitial();
        pending[0].complete(
          Ok(
            buildPage(
              [buildServiceOrderSummary(id: 1)],
              totalElements: 4,
              last: false,
            ),
          ),
        );
        await initial;
        expect(controller.hasMore, isTrue);

        final more = controller.loadMore();
        expect(controller.isLoadingMore, isTrue);
        final search = controller.updateSearch('B');
        expect(controller.isLoadingInitial, isTrue);
        expect(controller.isLoadingMore, isFalse);
        expect(requests[2].page, 0);
        expect(requests[2].q, 'B');

        pending[2].complete(
          Ok(
            buildPage(
              [buildServiceOrderSummary(id: 2, customerName: 'B')],
              totalElements: 2,
              last: false,
            ),
          ),
        );
        await search;
        pending[1].complete(
          Ok(
            buildPage(
              [buildServiceOrderSummary(id: 3)],
              totalElements: 4,
              last: true,
            ),
          ),
        );
        await more;

        expect(controller.items.map((o) => o.id), [2]);
        expect(controller.isLoadingInitial, isFalse);
        expect(controller.isLoadingMore, isFalse);
        expect(controller.query.q, 'B');
        expect(controller.hasMore, isTrue);

        final nextMore = controller.loadMore();
        expect(requests.last.page, 1);
        expect(requests.last.q, 'B');
        pending[3].complete(
          Ok(
            buildPage(
              [buildServiceOrderSummary(id: 4, customerName: 'B')],
              page: 1,
              totalElements: 2,
              last: true,
            ),
          ),
        );
        await nextMore;
        expect(controller.items.map((o) => o.id), [2, 4]);
        expect(controller.hasMore, isFalse);
      },
    );

    test(
      'busca durante refresh mostra loader inicial e a busca prevalece',
      () async {
        final requests = <ServiceOrderQuery>[];
        final pending = <Completer<Result<Page<ServiceOrderSummary>>>>[];
        final repo = FakeServiceOrderRepository()
          ..onList = (query) {
            requests.add(query);
            final completer = Completer<Result<Page<ServiceOrderSummary>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = ServiceOrdersListController(
          serviceOrderRepository: repo,
        );
        addTearDown(controller.dispose);

        final initial = controller.loadInitial();
        pending[0].complete(
          Ok(buildPage([buildServiceOrderSummary(id: 1)], totalElements: 1)),
        );
        await initial;

        final refresh = controller.refresh();
        expect(controller.isLoadingInitial, isFalse);
        expect(requests[1].page, 0);
        final search = controller.updateSearch('B');
        expect(controller.isLoadingInitial, isTrue);
        expect(requests[2].q, 'B');

        pending[1].complete(
          Ok(buildPage([buildServiceOrderSummary(id: 3)], totalElements: 1)),
        );
        await refresh;
        expect(controller.isLoadingInitial, isTrue);
        expect(controller.items.single.id, 1);

        pending[2].complete(
          Ok(buildPage([buildServiceOrderSummary(id: 2, customerName: 'B')])),
        );
        await search;
        expect(controller.isLoadingInitial, isFalse);
        expect(controller.items.single.id, 2);
        expect(controller.query.q, 'B');
      },
    );

    test(
      'retryLoadMore durante busca não faz pedido e a busca vence',
      () async {
        final requests = <ServiceOrderQuery>[];
        final pending = <Completer<Result<Page<ServiceOrderSummary>>>>[];
        final repo = FakeServiceOrderRepository()
          ..onList = (query) {
            requests.add(query);
            final completer = Completer<Result<Page<ServiceOrderSummary>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = ServiceOrdersListController(
          serviceOrderRepository: repo,
        );
        addTearDown(controller.dispose);

        final initial = controller.loadInitial();
        pending[0].complete(
          Ok(
            buildPage(
              [buildServiceOrderSummary(id: 1)],
              totalElements: 2,
              last: false,
            ),
          ),
        );
        await initial;

        final failingMore = controller.loadMore();
        pending[1].complete(const Err(NetworkFailure()));
        await failingMore;
        expect(controller.loadMoreFailed, isTrue);

        final search = controller.updateSearch('B');
        expect(requests.length, 3);
        await controller.retryLoadMore();
        expect(requests.length, 3);
        expect(controller.isLoadingInitial, isTrue);

        pending[2].complete(
          Ok(buildPage([buildServiceOrderSummary(id: 2, customerName: 'B')])),
        );
        await search;
        expect(controller.items.single.id, 2);
        expect(controller.query.q, 'B');
        expect(controller.loadMoreFailed, isFalse);
        expect(controller.hasLoadError, isFalse);
      },
    );

    test(
      'nova busca que falha limpa itens e total e liga hasLoadError',
      () async {
        final requests = <ServiceOrderQuery>[];
        final pending = <Completer<Result<Page<ServiceOrderSummary>>>>[];
        final repo = FakeServiceOrderRepository()
          ..onList = (query) {
            requests.add(query);
            final completer = Completer<Result<Page<ServiceOrderSummary>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = ServiceOrdersListController(
          serviceOrderRepository: repo,
        );
        addTearDown(controller.dispose);
        final messages = recordMessages(controller);

        final initial = controller.loadInitial();
        pending[0].complete(
          Ok(buildPage([buildServiceOrderSummary(id: 1)], totalElements: 1)),
        );
        await initial;

        final search = controller.updateSearch('B');
        pending[1].complete(const Err(NetworkFailure()));
        await search;

        expect(controller.items, isEmpty);
        expect(controller.totalElements, 0);
        expect(controller.hasLoadError, isTrue);
        expect(controller.query.q, 'B');
        expect(messages, [
          isUiError('Não foi possível carregar as ordens de serviço.'),
        ]);

        await controller.loadMore();
        expect(requests.length, 2);
      },
    );

    test(
      'refresh que falha mantém itens e página aplicada para o próximo loadMore',
      () async {
        final requests = <ServiceOrderQuery>[];
        final pending = <Completer<Result<Page<ServiceOrderSummary>>>>[];
        final repo = FakeServiceOrderRepository()
          ..onList = (query) {
            requests.add(query);
            final completer = Completer<Result<Page<ServiceOrderSummary>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = ServiceOrdersListController(
          serviceOrderRepository: repo,
        );
        addTearDown(controller.dispose);

        final initial = controller.loadInitial();
        pending[0].complete(
          Ok(
            buildPage(
              [buildServiceOrderSummary(id: 1)],
              totalElements: 36,
              last: false,
            ),
          ),
        );
        await initial;
        final more = controller.loadMore();
        pending[1].complete(
          Ok(
            buildPage(
              [buildServiceOrderSummary(id: 2)],
              page: 1,
              totalElements: 36,
              last: false,
            ),
          ),
        );
        await more;
        expect(controller.items.map((o) => o.id), [1, 2]);

        final refresh = controller.refresh();
        expect(requests[2].page, 0);
        pending[2].complete(const Err(NetworkFailure()));
        await refresh;

        expect(controller.items.map((o) => o.id), [1, 2]);
        expect(controller.hasLoadError, isFalse);
        expect(controller.totalElements, 36);
        expect(controller.query.page, 1);

        final nextMore = controller.loadMore();
        expect(requests.last.page, 2);
        pending[3].complete(
          Ok(
            buildPage(
              [buildServiceOrderSummary(id: 3)],
              page: 2,
              totalElements: 36,
              last: true,
            ),
          ),
        );
        await nextMore;
        expect(controller.items.map((o) => o.id), [1, 2, 3]);
      },
    );

    test(
      'refresh a partir do erro mantém hasLoadError até o sucesso',
      () async {
        final pending = <Completer<Result<Page<ServiceOrderSummary>>>>[];
        final repo = FakeServiceOrderRepository()
          ..onList = (_) {
            final completer = Completer<Result<Page<ServiceOrderSummary>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = ServiceOrdersListController(
          serviceOrderRepository: repo,
        );
        addTearDown(controller.dispose);
        final states = <({bool empty, bool error, bool loading})>[];
        controller.addListener(() {
          states.add((
            empty: controller.items.isEmpty,
            error: controller.hasLoadError,
            loading: controller.isLoadingInitial,
          ));
        });

        final initial = controller.loadInitial();
        pending[0].complete(const Err(NetworkFailure()));
        await initial;
        expect(controller.hasLoadError, isTrue);
        expect(controller.items, isEmpty);
        states.clear();

        final refreshing = controller.refresh();
        expect(controller.hasLoadError, isTrue);
        expect(controller.isLoadingInitial, isFalse);
        expect(states, isNotEmpty);
        pending[1].complete(
          Ok(buildPage([buildServiceOrderSummary(id: 1)], totalElements: 1)),
        );
        await refreshing;

        expect(controller.items.single.id, 1);
        expect(controller.hasLoadError, isFalse);
        expect(controller.isLoadingInitial, isFalse);
        for (final state in states) {
          expect(state.empty && !state.error && !state.loading, isFalse);
        }
      },
    );

    test(
      'loadInitial limpa hasLoadError ao iniciar a nova tentativa',
      () async {
        final pending = <Completer<Result<Page<ServiceOrderSummary>>>>[];
        final repo = FakeServiceOrderRepository()
          ..onList = (_) {
            final completer = Completer<Result<Page<ServiceOrderSummary>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = ServiceOrdersListController(
          serviceOrderRepository: repo,
        );
        addTearDown(controller.dispose);

        final initial = controller.loadInitial();
        pending[0].complete(const Err(NetworkFailure()));
        await initial;
        expect(controller.hasLoadError, isTrue);

        final retry = controller.loadInitial();
        expect(controller.hasLoadError, isFalse);
        expect(controller.isLoadingInitial, isTrue);
        pending[1].complete(Ok(buildPage([], totalElements: 0)));
        await retry;

        expect(controller.hasLoadError, isFalse);
        expect(controller.items, isEmpty);
      },
    );

    test('refresh sem itens e com falha liga hasLoadError', () async {
      final pending = <Completer<Result<Page<ServiceOrderSummary>>>>[];
      final repo = FakeServiceOrderRepository()
        ..onList = (_) {
          final completer = Completer<Result<Page<ServiceOrderSummary>>>();
          pending.add(completer);
          return completer.future;
        };
      final controller = ServiceOrdersListController(
        serviceOrderRepository: repo,
      );
      addTearDown(controller.dispose);

      final initial = controller.loadInitial();
      pending[0].complete(Ok(buildPage(const [], totalElements: 0)));
      await initial;
      expect(controller.hasLoadError, isFalse);

      final refreshing = controller.refresh();
      pending[1].complete(const Err(NetworkFailure()));
      await refreshing;

      expect(controller.items, isEmpty);
      expect(controller.hasLoadError, isTrue);
    });
  });
}
