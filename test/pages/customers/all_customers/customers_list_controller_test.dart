import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_search_filter.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/customers_list_controller.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';

import '../../../support/fixtures/service_order_fixture.dart';
import '../../../support/ui_message_recorder.dart';

class _FakeCustomerRepository extends Fake implements CustomerRepository {
  Future<Result<Page<MinifiedCustomerModel>>> Function(
    CustomerSearchFilter? filter,
  )?
  onSearch;

  @override
  Future<Result<Page<MinifiedCustomerModel>>> searchCustomers(
    CustomerSearchFilter? filter,
  ) => onSearch!(filter);
}

MinifiedCustomerModel _customer(int id, String name) => MinifiedCustomerModel(
  customerId: id,
  name: name,
  createdAt: DateTime(2026, 11, 1),
  cpf: '12345678901',
  mainPhone: '11999990000',
  email: null,
  gender: 'F',
);

void main() {
  group('CustomersListController', () {
    test(
      'loads initial page, appends more, and handles loadMoreFailed',
      () async {
        var calls = 0;
        final repo = _FakeCustomerRepository();
        repo.onSearch = (filter) async {
          calls++;
          if (filter?.page == 0) {
            return Ok(
              buildPage(
                [_customer(1, 'Ana')],
                page: 0,
                totalElements: 2,
                last: false,
              ),
            );
          }
          if (calls == 2) return const Err(NetworkFailure());
          return Ok(
            buildPage(
              [_customer(2, 'Bruno')],
              page: 1,
              totalElements: 2,
              last: true,
            ),
          );
        };

        final controller = CustomersListController(customerRepository: repo);
        addTearDown(controller.dispose);

        await controller.loadInitial();
        expect(controller.items.length, 1);

        await controller.loadMore();
        expect(controller.loadMoreFailed, isTrue);

        await controller.retryLoadMore();
        expect(controller.loadMoreFailed, isFalse);
        expect(controller.items.length, 2);
      },
    );

    test('toggleSort flips direction and reloads', () async {
      final directions = <String>[];
      final repo = _FakeCustomerRepository();
      repo.onSearch = (filter) async {
        directions.add(filter?.ordenation?.orderByDirection ?? '');
        return Ok(buildPage([]));
      };

      final controller = CustomersListController(customerRepository: repo);
      addTearDown(controller.dispose);

      await controller.loadInitial();
      await controller.toggleSort(CustomerSortField.name);

      expect(directions, ['ASC', 'DESC']);
    });

    test(
      'refresh mantém clientes na tela e não liga o loader inicial',
      () async {
        var calls = 0;
        final gate = Completer<Result<Page<MinifiedCustomerModel>>>();
        final repo = _FakeCustomerRepository();
        repo.onSearch = (filter) {
          calls++;
          if (calls == 1) {
            return Future.value(Ok(buildPage([_customer(1, 'Ana')])));
          }
          return gate.future;
        };

        final controller = CustomersListController(customerRepository: repo);
        addTearDown(controller.dispose);
        await controller.loadInitial();
        expect(controller.items.map((c) => c.name), ['Ana']);

        final refreshing = controller.refresh();

        expect(controller.isLoadingInitial, isFalse);
        expect(controller.items.map((c) => c.name), ['Ana']);

        gate.complete(Ok(buildPage([_customer(2, 'Bia')])));
        await refreshing;

        expect(controller.isLoadingInitial, isFalse);
        expect(controller.items.map((c) => c.name), ['Bia']);
      },
    );

    for (final newestFirst in [true, false]) {
      test(
        'busca A depois B durante a carga vence B (${newestFirst ? 'B termina primeiro' : 'A termina primeiro'})',
        () async {
          final requests = <String?>[];
          final pending =
              <String, Completer<Result<Page<MinifiedCustomerModel>>>>{
                'Ana': Completer(),
                'Bruno': Completer(),
              };
          final repo = _FakeCustomerRepository()
            ..onSearch = (filter) {
              requests.add(filter?.searchName);
              return pending[filter?.searchName]!.future;
            };
          final controller = CustomersListController(customerRepository: repo);
          addTearDown(controller.dispose);
          final messages = recordMessages(controller);

          final first = controller.updateSearch('Ana');
          final second = controller.updateSearch('Bruno');
          expect(requests, ['Ana', 'Bruno']);

          final aPage = Ok(
            buildPage([_customer(1, 'Ana')], totalElements: 10, last: true),
          );
          final bPage = Ok(
            buildPage([_customer(2, 'Bruno')], totalElements: 1, last: true),
          );

          if (newestFirst) {
            pending['Bruno']!.complete(bPage);
            await second;
            pending['Ana']!.complete(aPage);
            await first;
          } else {
            pending['Ana']!.complete(aPage);
            await first;
            expect(controller.items, isEmpty);
            expect(controller.totalElements, 0);
            expect(controller.isLoadingInitial, isTrue);
            pending['Bruno']!.complete(bPage);
            await second;
          }

          expect(controller.items.single.name, 'Bruno');
          expect(controller.totalElements, 1);
          expect(controller.searchTerm, 'Bruno');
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
              <String, Completer<Result<Page<MinifiedCustomerModel>>>>{
                'Ana': Completer(),
                'Bruno': Completer(),
              };
          final repo = _FakeCustomerRepository()
            ..onSearch = (filter) => pending[filter?.searchName]!.future;
          final controller = CustomersListController(customerRepository: repo);
          addTearDown(controller.dispose);
          final messages = recordMessages(controller);

          final first = controller.updateSearch('Ana');
          final second = controller.updateSearch('Bruno');
          final bPage = Ok(
            buildPage([_customer(2, 'Bruno')], totalElements: 1, last: true),
          );

          if (newestFirst) {
            pending['Bruno']!.complete(bPage);
            await second;
            pending['Ana']!.complete(const Err(NetworkFailure()));
            await first;
          } else {
            pending['Ana']!.complete(const Err(NetworkFailure()));
            await first;
            expect(messages, isEmpty);
            expect(controller.hasLoadError, isFalse);
            expect(controller.isLoadingInitial, isTrue);
            pending['Bruno']!.complete(bPage);
            await second;
          }

          expect(controller.items.single.name, 'Bruno');
          expect(controller.hasLoadError, isFalse);
          expect(controller.searchTerm, 'Bruno');
          expect(messages, isEmpty);
        },
      );
    }

    test(
      'trocar ordenação durante a carga mantém pedido, lista e pílula alinhados',
      () async {
        final filters = <CustomerSearchFilter?>[];
        final pending = <Completer<Result<Page<MinifiedCustomerModel>>>>[];
        final repo = _FakeCustomerRepository()
          ..onSearch = (filter) {
            filters.add(filter);
            final completer = Completer<Result<Page<MinifiedCustomerModel>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = CustomersListController(customerRepository: repo);
        addTearDown(controller.dispose);

        final first = controller.loadInitial();
        final second = controller.toggleSort(CustomerSortField.id);
        expect(filters[1]?.ordenation?.orderByField, 'id');
        expect(filters[1]?.ordenation?.orderByDirection, 'ASC');

        pending[1].complete(
          Ok(buildPage([_customer(2, 'Bruno')], totalElements: 1, last: true)),
        );
        await second;
        pending[0].complete(
          Ok(buildPage([_customer(1, 'Ana')], totalElements: 10, last: true)),
        );
        await first;

        expect(controller.sortField, CustomerSortField.id);
        expect(controller.sortAsc, isTrue);
        expect(filters.last?.ordenation?.orderByField, 'id');
        expect(filters.last?.ordenation?.orderByDirection, 'ASC');
        expect(controller.items.single.name, 'Bruno');
      },
    );

    test(
      'busca durante loadMore mostra loader inicial e descarta a página antiga',
      () async {
        final filters = <CustomerSearchFilter?>[];
        final pending = <Completer<Result<Page<MinifiedCustomerModel>>>>[];
        final repo = _FakeCustomerRepository()
          ..onSearch = (filter) {
            filters.add(filter);
            final completer = Completer<Result<Page<MinifiedCustomerModel>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = CustomersListController(customerRepository: repo);
        addTearDown(controller.dispose);

        final initial = controller.loadInitial();
        pending[0].complete(
          Ok(buildPage([_customer(1, 'Ana')], totalElements: 4, last: false)),
        );
        await initial;
        expect(controller.hasMore, isTrue);

        final more = controller.loadMore();
        expect(controller.isLoadingMore, isTrue);
        final search = controller.updateSearch('Bruno');
        expect(controller.isLoadingInitial, isTrue);
        expect(controller.isLoadingMore, isFalse);
        expect(filters[2]?.page, 0);
        expect(filters[2]?.searchName, 'Bruno');

        pending[2].complete(
          Ok(buildPage([_customer(2, 'Bruno')], totalElements: 2, last: false)),
        );
        await search;
        pending[1].complete(
          Ok(buildPage([_customer(3, 'Ana')], totalElements: 4, last: true)),
        );
        await more;

        expect(controller.items.map((c) => c.name), ['Bruno']);
        expect(controller.isLoadingInitial, isFalse);
        expect(controller.isLoadingMore, isFalse);
        expect(controller.searchTerm, 'Bruno');
        expect(controller.hasMore, isTrue);

        final nextMore = controller.loadMore();
        expect(filters.last?.page, 1);
        expect(filters.last?.searchName, 'Bruno');
        pending[3].complete(
          Ok(
            buildPage(
              [_customer(4, 'Bruno')],
              page: 1,
              totalElements: 2,
              last: true,
            ),
          ),
        );
        await nextMore;
        expect(controller.items.map((c) => c.name), ['Bruno', 'Bruno']);
        expect(controller.hasMore, isFalse);
      },
    );

    test(
      'busca durante refresh mostra loader inicial e a busca prevalece',
      () async {
        final filters = <CustomerSearchFilter?>[];
        final pending = <Completer<Result<Page<MinifiedCustomerModel>>>>[];
        final repo = _FakeCustomerRepository()
          ..onSearch = (filter) {
            filters.add(filter);
            final completer = Completer<Result<Page<MinifiedCustomerModel>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = CustomersListController(customerRepository: repo);
        addTearDown(controller.dispose);

        final initial = controller.loadInitial();
        pending[0].complete(
          Ok(buildPage([_customer(1, 'Ana')], totalElements: 1)),
        );
        await initial;

        final refresh = controller.refresh();
        expect(controller.isLoadingInitial, isFalse);
        expect(filters[1]?.page, 0);
        final search = controller.updateSearch('Bruno');
        expect(controller.isLoadingInitial, isTrue);
        expect(filters[2]?.searchName, 'Bruno');

        pending[1].complete(
          Ok(buildPage([_customer(3, 'Bia')], totalElements: 1)),
        );
        await refresh;
        expect(controller.isLoadingInitial, isTrue);
        expect(controller.items.single.name, 'Ana');

        pending[2].complete(
          Ok(buildPage([_customer(2, 'Bruno')], totalElements: 1)),
        );
        await search;
        expect(controller.isLoadingInitial, isFalse);
        expect(controller.items.single.name, 'Bruno');
        expect(controller.searchTerm, 'Bruno');
      },
    );

    test(
      'retryLoadMore durante busca não faz pedido e a busca vence',
      () async {
        final filters = <CustomerSearchFilter?>[];
        final pending = <Completer<Result<Page<MinifiedCustomerModel>>>>[];
        final repo = _FakeCustomerRepository()
          ..onSearch = (filter) {
            filters.add(filter);
            final completer = Completer<Result<Page<MinifiedCustomerModel>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = CustomersListController(customerRepository: repo);
        addTearDown(controller.dispose);

        final initial = controller.loadInitial();
        pending[0].complete(
          Ok(buildPage([_customer(1, 'Ana')], totalElements: 2, last: false)),
        );
        await initial;

        final failingMore = controller.loadMore();
        pending[1].complete(const Err(NetworkFailure()));
        await failingMore;
        expect(controller.loadMoreFailed, isTrue);

        final search = controller.updateSearch('Bruno');
        expect(filters.length, 3);
        await controller.retryLoadMore();
        expect(filters.length, 3);
        expect(controller.isLoadingInitial, isTrue);

        pending[2].complete(
          Ok(buildPage([_customer(2, 'Bruno')], totalElements: 1)),
        );
        await search;
        expect(controller.items.single.name, 'Bruno');
        expect(controller.searchTerm, 'Bruno');
        expect(controller.loadMoreFailed, isFalse);
        expect(controller.hasLoadError, isFalse);
      },
    );

    test(
      'nova busca que falha limpa itens e total e liga hasLoadError',
      () async {
        final filters = <CustomerSearchFilter?>[];
        final pending = <Completer<Result<Page<MinifiedCustomerModel>>>>[];
        final repo = _FakeCustomerRepository()
          ..onSearch = (filter) {
            filters.add(filter);
            final completer = Completer<Result<Page<MinifiedCustomerModel>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = CustomersListController(customerRepository: repo);
        addTearDown(controller.dispose);
        final messages = recordMessages(controller);

        final initial = controller.loadInitial();
        pending[0].complete(
          Ok(buildPage([_customer(1, 'Ana')], totalElements: 1)),
        );
        await initial;

        final search = controller.updateSearch('Bruno');
        pending[1].complete(const Err(NetworkFailure()));
        await search;

        expect(controller.items, isEmpty);
        expect(controller.totalElements, 0);
        expect(controller.hasLoadError, isTrue);
        expect(controller.searchTerm, 'Bruno');
        expect(messages, [isUiError('Não foi possível carregar os clientes.')]);

        await controller.loadMore();
        expect(filters.length, 2);
      },
    );

    test(
      'refresh que falha mantém itens e página aplicada para o próximo loadMore',
      () async {
        final filters = <CustomerSearchFilter?>[];
        final pending = <Completer<Result<Page<MinifiedCustomerModel>>>>[];
        final repo = _FakeCustomerRepository()
          ..onSearch = (filter) {
            filters.add(filter);
            final completer = Completer<Result<Page<MinifiedCustomerModel>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = CustomersListController(customerRepository: repo);
        addTearDown(controller.dispose);

        final initial = controller.loadInitial();
        pending[0].complete(
          Ok(buildPage([_customer(1, 'Ana')], totalElements: 36, last: false)),
        );
        await initial;
        final more = controller.loadMore();
        pending[1].complete(
          Ok(
            buildPage(
              [_customer(2, 'Bia')],
              page: 1,
              totalElements: 36,
              last: false,
            ),
          ),
        );
        await more;
        expect(controller.items.map((c) => c.name), ['Ana', 'Bia']);

        final refresh = controller.refresh();
        expect(filters[2]?.page, 0);
        pending[2].complete(const Err(NetworkFailure()));
        await refresh;

        expect(controller.items.map((c) => c.name), ['Ana', 'Bia']);
        expect(controller.hasLoadError, isFalse);
        expect(controller.totalElements, 36);

        final nextMore = controller.loadMore();
        expect(filters.last?.page, 2);
        pending[3].complete(
          Ok(
            buildPage(
              [_customer(3, 'Caio')],
              page: 2,
              totalElements: 36,
              last: true,
            ),
          ),
        );
        await nextMore;
        expect(controller.items.map((c) => c.name), ['Ana', 'Bia', 'Caio']);
      },
    );

    test(
      'refresh a partir do erro mantém hasLoadError até o sucesso',
      () async {
        final pending = <Completer<Result<Page<MinifiedCustomerModel>>>>[];
        final repo = _FakeCustomerRepository()
          ..onSearch = (_) {
            final completer = Completer<Result<Page<MinifiedCustomerModel>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = CustomersListController(customerRepository: repo);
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
          Ok(buildPage([_customer(1, 'Bruno')], totalElements: 1)),
        );
        await refreshing;

        expect(controller.items.single.name, 'Bruno');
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
        final pending = <Completer<Result<Page<MinifiedCustomerModel>>>>[];
        final repo = _FakeCustomerRepository()
          ..onSearch = (_) {
            final completer = Completer<Result<Page<MinifiedCustomerModel>>>();
            pending.add(completer);
            return completer.future;
          };
        final controller = CustomersListController(customerRepository: repo);
        addTearDown(controller.dispose);

        final initial = controller.loadInitial();
        pending[0].complete(const Err(NetworkFailure()));
        await initial;
        expect(controller.hasLoadError, isTrue);

        final retry = controller.loadInitial();
        expect(controller.hasLoadError, isFalse);
        expect(controller.isLoadingInitial, isTrue);
        pending[1].complete(Ok(buildPage(const [], totalElements: 0)));
        await retry;

        expect(controller.hasLoadError, isFalse);
        expect(controller.items, isEmpty);
      },
    );

    test('refresh sem itens e com falha liga hasLoadError', () async {
      final pending = <Completer<Result<Page<MinifiedCustomerModel>>>>[];
      final repo = _FakeCustomerRepository()
        ..onSearch = (_) {
          final completer = Completer<Result<Page<MinifiedCustomerModel>>>();
          pending.add(completer);
          return completer.future;
        };
      final controller = CustomersListController(customerRepository: repo);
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
