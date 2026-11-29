import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_search_filter.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/all_customers_page.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:provider/provider.dart';

import '../../../support/fixtures/service_order_fixture.dart';

class _FakeCustomerRepository extends Fake implements CustomerRepository {
  @override
  Future<Result<Page<MinifiedCustomerModel>>> searchCustomers(
    CustomerSearchFilter? filter,
  ) async {
    return Ok(
      buildPage([
        MinifiedCustomerModel(
          customerId: 10,
          name: 'Maria Silva',
          createdAt: DateTime(2026, 11, 1),
          cpf: '12345678901',
          mainPhone: '11999990000',
          email: null,
          gender: 'F',
        ),
      ]),
    );
  }
}

void main() {
  testWidgets('AllCustomersPage renders header, count, and customer cards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CustomerRepository>.value(value: _FakeCustomerRepository()),
          ChangeNotifierProvider(create: (_) => WsDrawerController()),
        ],
        child: const MaterialApp(home: AllCustomersPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clientes'), findsWidgets);
    expect(find.text('1 clientes encontrados'), findsOneWidget);
    expect(find.text('Maria Silva'), findsOneWidget);
  });
}
