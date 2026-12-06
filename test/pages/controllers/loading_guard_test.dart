// ignore_for_file: unawaited_futures
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/models/customer/input_customer.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/controllers/customer_detail_controller.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/controllers/customer_register_controller.dart';
import 'package:flutter_workshop_front/pages/setup/setup_controller.dart';

import '../../support/fakes/fake_auth_service.dart';
import '../../support/fakes/fake_customer_repository.dart';

// ---------------------------------------------------------------------------
// Stubs
// ---------------------------------------------------------------------------

FakeCustomerRepository _blockingCustomerRepository() => FakeCustomerRepository(
  onCreateCustomer: (_) => Completer<Result<CustomerModel>>().future,
  onGetCustomer: (_) => Completer<Result<CustomerModel>>().future,
  onUpdateCustomer: (_, __) => Completer<Result<CustomerModel>>().future,
);

// ---------------------------------------------------------------------------
// Testes
// ---------------------------------------------------------------------------

void main() {
  // -------------------------------------------------------------------------
  group('SetupController — guard de autenticação', () {
    test(
      'authenticate retorna false imediatamente quando isLoading=true',
      () async {
        final controller = SetupController(authService: FakeAuthService());
        controller.isLoading = true;

        final result = await controller.authenticate('api-key');

        expect(result, false);
        // flag não foi resetada (método retornou antes do finally)
        expect(controller.isLoading, true);
      },
    );
  });

  // -------------------------------------------------------------------------
  group('CustomerRegisterController — guard de criação', () {
    test('segunda chamada concorrente é ignorada pelo guard', () async {
      final repo = _blockingCustomerRepository();
      final controller = CustomerRegisterController(repo);

      // Primeira chamada: bloqueia no repositório
      controller.createCustomer(InputCustomer.empty());
      expect(controller.isCreatingCustomer, true);
      expect(repo.createCalls, 1);

      // Segunda chamada enquanto a primeira ainda está em progresso
      final result = await controller.createCustomer(InputCustomer.empty());

      expect(result, isNull);
      expect(repo.createCalls, 1); // sem nova chamada ao serviço
    });
  });

  // -------------------------------------------------------------------------
  group('CustomerDetailController — guard de carregamento', () {
    test('segunda chamada concorrente a fetchCustomer é ignorada', () async {
      final repo = _blockingCustomerRepository();
      final controller = CustomerDetailController(repo);

      // Primeira chamada: bloqueia no repositório
      controller.fetchCustomer(1);
      expect(controller.isLoading, true);
      expect(repo.getCalls, 1);

      // Segunda chamada enquanto a primeira ainda está em progresso
      await controller.fetchCustomer(1);

      expect(repo.getCalls, 1);
    });

    test('segunda chamada concorrente a updateCustomer é ignorada', () async {
      final repo = _blockingCustomerRepository();
      final controller = CustomerDetailController(repo);

      // Primeira chamada: bloqueia no repositório
      controller.updateCustomer(1);
      expect(controller.isLoading, true);
      expect(repo.updateCalls, 1);

      // Segunda chamada enquanto a primeira ainda está em progresso
      final result = await controller.updateCustomer(1);

      expect(result, false);
      expect(repo.updateCalls, 1);
    });
  });
}
