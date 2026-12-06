import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_search_filter.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/controllers/all_customer_controller.dart';

import '../../../../support/fakes/fake_customer_repository.dart';
import '../../../../support/fixtures/customer_fixture.dart';
import '../../../../support/fixtures/page_fixture.dart';
import '../../../../support/ui_message_recorder.dart';

MinifiedCustomerModel _customer(int id, String name) => MinifiedCustomerModel(
  customerId: id,
  name: name,
  createdAt: DateTime(2026, 1, 1),
  cpf: '00000000000',
  mainPhone: '11999999999',
  email: null,
  gender: 'OTHER',
);

(
  FakeCustomerRepository,
  List<(CustomerSearchFilter?, Completer<Result<Page<MinifiedCustomerModel>>>)>,
)
_pendingCustomerRepo() {
  final pending =
      <
        (CustomerSearchFilter?, Completer<Result<Page<MinifiedCustomerModel>>>)
      >[];
  final repo = FakeCustomerRepository(
    onSearchCustomers: (filter) {
      final completer = Completer<Result<Page<MinifiedCustomerModel>>>();
      pending.add((filter, completer));
      return completer.future;
    },
  );
  return (repo, pending);
}

void main() {
  group('AllCustomerController', () {
    test('carrega a primeira página sem publicar mensagem', () async {
      final controller = AllCustomerController(
        customerRepository: FakeCustomerRepository(
          searchCustomersResult: Ok(makePage([makeMinifiedCustomer()])),
        ),
      );
      final messages = recordMessages(controller);

      await Future<void>.delayed(Duration.zero);

      expect(controller.customers, hasLength(1));
      expect(messages, isEmpty);
    });

    test('falha na primeira página publica a mensagem fixa', () async {
      final controller = AllCustomerController(
        customerRepository: FakeCustomerRepository(
          searchCustomersResult: const Err(
            ValidationFailure(message: 'ignorada', code: '1', statusCode: 422),
          ),
        ),
      );
      final messages = recordMessages(controller);

      await Future<void>.delayed(Duration.zero);

      expect(messages, [
        isUiError('Erro ao buscar clientes. Tente novamente.'),
      ]);
      expect(controller.customers, isEmpty);
    });
  });

  group('AllCustomerController.refresh', () {
    test('recarrega a primeira página mantendo o termo de busca', () async {
      final (repo, pending) = _pendingCustomerRepo();
      final controller = AllCustomerController(customerRepository: repo);
      pending[0].$2.complete(Ok(makePage(const [], number: 0, last: true)));

      final search = controller.searchCustomers('Maria');
      pending[1].$2.complete(
        Ok(makePage([_customer(1, 'Maria')], number: 0, last: true)),
      );
      await search;

      final refresh = controller.reload();
      expect(pending.length, 3);
      expect(pending[2].$1?.searchName, 'Maria');
      expect(pending[2].$1?.page, 0);
      pending[2].$2.complete(
        Ok(
          makePage(
            [_customer(1, 'Maria'), _customer(2, 'Maria Nova')],
            number: 0,
            last: true,
          ),
        ),
      );
      await refresh;

      expect(controller.customers.map((c) => c.name), ['Maria', 'Maria Nova']);
    });
  });

  group('AllCustomerController concorrência e paginação', () {
    test(
      'busca iniciada durante loading não é descartada e resposta antiga é ignorada',
      () async {
        final (repo, pending) = _pendingCustomerRepo();
        final controller = AllCustomerController(customerRepository: repo);

        expect(controller.isLoading, true);
        expect(pending.length, 1);

        // Segunda busca dispara enquanto a primeira ainda está em voo
        final secondFuture = controller.searchCustomers('Maria');
        expect(pending.length, 2);

        // Segunda busca responde primeiro
        pending[1].$2.complete(
          Ok(makePage([_customer(2, 'Maria')], number: 0, last: true)),
        );
        await secondFuture;

        expect(controller.isLoading, false);
        expect(controller.customers.map((c) => c.name), ['Maria']);

        // Primeira busca responde atrasada: deve ser ignorada
        pending[0].$2.complete(
          Ok(makePage([_customer(1, 'Antigo')], number: 0, last: true)),
        );
        await Future<void>.delayed(Duration.zero);

        expect(controller.customers.map((c) => c.name), ['Maria']);
      },
    );

    test(
      'loadMore em voo de busca antiga não entra nos resultados da nova busca',
      () async {
        final (repo, pending) = _pendingCustomerRepo();
        final controller = AllCustomerController(customerRepository: repo);

        pending[0].$2.complete(
          Ok(makePage([_customer(1, 'Inicial')], number: 0, last: false)),
        );
        await Future<void>.delayed(Duration.zero);

        // Inicia loadMore da busca antiga
        final loadMoreFuture = controller.loadMore();
        expect(controller.isLoadingMore, true);
        expect(pending.length, 2);

        // Antes do loadMore responder, usuário faz nova busca
        final newSearchFuture = controller.searchCustomers('Novo');
        expect(controller.isLoadingMore, false);
        expect(pending.length, 3);

        pending[2].$2.complete(
          Ok(makePage([_customer(99, 'Novo')], number: 0, last: true)),
        );
        await newSearchFuture;

        // Agora o loadMore antigo responde: deve ser ignorado
        pending[1].$2.complete(
          Ok(makePage([_customer(2, 'PaginaAntiga')], number: 1, last: true)),
        );
        await loadMoreFuture;

        expect(controller.customers.map((c) => c.name), ['Novo']);
      },
    );
  });
}
