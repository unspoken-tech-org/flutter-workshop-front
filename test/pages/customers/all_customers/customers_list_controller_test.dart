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
  });
}
