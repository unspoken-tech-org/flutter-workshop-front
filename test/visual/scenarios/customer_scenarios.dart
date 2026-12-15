import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/duplicate_merge_page.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/all_customers_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_detail_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/customer_register_page.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:go_router/go_router.dart';

import '../../support/fakes/fake_customer_repository.dart';
import '../../support/fakes/fake_service_order_repositories.dart';
import '../../support/fixtures/device_statistics_fixture.dart';
import '../../support/fixtures/service_order_fixture.dart';
import '../visual_fixtures.dart';
import '../visual_harness.dart';

Map<String, VisualScenario> buildCustomerAndHomeScenarios() => {
  'home': const VisualScenario(builder: _buildHome, fullApp: true),
  'home__empty': const VisualScenario(builder: _buildHomeEmpty, fullApp: true),
  'customers_list': const VisualScenario(
    builder: _buildCustomersList,
    fullApp: true,
  ),
  'customers_list__empty': const VisualScenario(
    builder: _buildCustomersListEmpty,
    fullApp: true,
  ),
  'customers_list__error': const VisualScenario(
    builder: _buildCustomersListError,
    fullApp: true,
  ),
  'customers_list__shimmer': const VisualScenario(
    builder: _buildCustomersListShimmer,
    fullApp: true,
  ),
  'customer_detail': const VisualScenario(builder: _buildCustomerDetail),
  'customer_detail__edit': VisualScenario(
    builder: _buildCustomerDetail,
    afterPump: (tester) async {
      final btn = find.text('Editar cliente');
      if (btn.evaluate().isNotEmpty) {
        await tester.ensureVisible(btn.first);
        await tester.tap(btn.first);
        await pumpFrames(tester);
      }
    },
  ),
  'customer_detail__sem_aparelhos': const VisualScenario(
    builder: _buildCustomerDetailNoDevices,
  ),
  'customer_detail__shimmer': const VisualScenario(
    builder: _buildCustomerDetailShimmer,
  ),
  'customer_register': VisualScenario(
    builder: _buildCustomerRegister,
    fullApp: true,
    afterPump: (tester) async {
      final listContext = tester.element(find.byType(AllCustomersPage));
      unawaited(GoRouter.of(listContext).pushNamed(CustomerRegisterPage.route));
      await pumpFrames(tester);
      final addButton = find.bySemanticsIdentifier('secondaryPhone.add');
      await tester.ensureVisible(addButton);
      await tester.tap(addButton);
      await pumpFrames(tester);
      final nameField = find.descendant(
        of: find.bySemanticsIdentifier('secondaryPhone.0.name'),
        matching: find.byType(EditableText),
      );
      final numberField = find.descendant(
        of: find.bySemanticsIdentifier('secondaryPhone.0.number'),
        matching: find.byType(EditableText),
      );
      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Trabalho');
      await tester.ensureVisible(numberField);
      await tester.enterText(numberField, '1133334444');
      FocusManager.instance.primaryFocus?.unfocus();
      await pumpFrames(tester);
    },
  ),
  'duplicates_merge': const VisualScenario(builder: _buildDuplicatesMerge),
  'duplicates_merge__empty': const VisualScenario(
    builder: _buildDuplicatesMergeEmpty,
  ),
};

Widget _buildHome() {
  final orderRepo = FakeServiceOrderRepository();
  orderRepo.onGetStatistics = () async => Ok(makeStitchHomeStatistics());
  orderRepo.onList = (query) async {
    if (query.urgency == true && query.revision == true) {
      return Ok(buildPage(const [], size: 1, totalElements: 0, last: true));
    }
    final orders = makeStitchHomeOrders();
    return Ok(
      buildPage(orders, size: 10, totalElements: orders.length, last: true),
    );
  };
  final deviceRepo = FakeCustomerDeviceRepository();
  deviceRepo.onFindDuplicateCandidates = (_, _) async => Ok(
    buildPage(
      makeRichDuplicateGroups(),
      size: 1,
      totalElements: 2,
      last: false,
    ),
  );

  return wrapWithProviders(
    serviceOrderRepository: orderRepo,
    customerDeviceRepository: deviceRepo,
    child: _homeApp(),
  );
}

Widget _homeApp() {
  return MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: WsTheme.light(disablePageTransitions: true),
    routerConfig: GoRouter(
      initialLocation: HomePage.route,
      routes: [
        GoRoute(
          path: HomePage.route,
          name: HomePage.route,
          builder: (_, _) => const HomePage(),
        ),
      ],
    ),
  );
}

Widget _buildHomeEmpty() {
  final orderRepo = FakeServiceOrderRepository();
  orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
  orderRepo.onList = (_) async =>
      Ok(buildPage(const [], size: 10, totalElements: 0, last: true));
  final deviceRepo = FakeCustomerDeviceRepository();
  deviceRepo.onFindDuplicateCandidates = (_, _) async =>
      Ok(buildPage(const [], size: 1, totalElements: 0, last: true));

  return wrapWithProviders(
    serviceOrderRepository: orderRepo,
    customerDeviceRepository: deviceRepo,
    child: _homeApp(),
  );
}

Widget _customersRouterApp({
  required FakeCustomerRepository customerRepository,
  required List<RouteBase> routes,
  String initialLocation = '/customer/all',
}) {
  return wrapWithProviders(
    customerRepository: customerRepository,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: WsTheme.light(disablePageTransitions: true),
      routerConfig: GoRouter(initialLocation: initialLocation, routes: routes),
    ),
  );
}

GoRoute _allCustomersRoute() => GoRoute(
  path: '/customer/all',
  name: AllCustomersPage.route,
  builder: (_, _) => const AllCustomersPage(),
);

Widget _buildCustomersList() {
  final customers = makeRichMinifiedCustomers();
  final customerRepo = FakeCustomerRepository(
    onSearchCustomers: (_) async => Ok(
      buildPage(
        customers,
        size: 15,
        totalElements: customers.length,
        last: true,
      ),
    ),
  );

  return _customersRouterApp(
    customerRepository: customerRepo,
    routes: [_allCustomersRoute()],
  );
}

Widget _buildCustomersListEmpty() {
  final customerRepo = FakeCustomerRepository(
    onSearchCustomers: (_) async =>
        Ok(buildPage(const [], size: 15, totalElements: 0, last: true)),
  );

  return _customersRouterApp(
    customerRepository: customerRepo,
    routes: [_allCustomersRoute()],
  );
}

Widget _buildCustomersListError() {
  return _customersRouterApp(
    customerRepository: FakeCustomerRepository(
      searchCustomersResult: const Err(NetworkFailure()),
    ),
    routes: [_allCustomersRoute()],
  );
}

Widget _buildCustomersListShimmer() {
  final pending = Completer<Result<Page<MinifiedCustomerModel>>>();
  final customerRepo = FakeCustomerRepository(
    onSearchCustomers: (_) => pending.future,
  );

  return _customersRouterApp(
    customerRepository: customerRepo,
    routes: [_allCustomersRoute()],
  );
}

Widget _buildCustomerDetail() {
  final customerRepo = FakeCustomerRepository(
    onGetCustomer: (_) async => Ok(makeRichCustomerDetail()),
  );
  final deviceRepo = FakeCustomerDeviceRepository()
    ..onListByCustomer = (_) async => Ok(makeRichCustomerDevices());

  return wrapWithProviders(
    customerRepository: customerRepo,
    customerDeviceRepository: deviceRepo,
    child: const CustomerDetailPage(customerId: 10),
  );
}

Widget _buildCustomerDetailNoDevices() {
  final customerRepo = FakeCustomerRepository(
    onGetCustomer: (_) async => Ok(makeRichCustomerDetail()),
  );
  final deviceRepo = FakeCustomerDeviceRepository()
    ..onListByCustomer = (_) async => const Ok([]);

  return wrapWithProviders(
    customerRepository: customerRepo,
    customerDeviceRepository: deviceRepo,
    child: const CustomerDetailPage(customerId: 10),
  );
}

Widget _buildCustomerDetailShimmer() {
  final pending = Completer<Result<CustomerModel>>();
  final customerRepo = FakeCustomerRepository(
    onGetCustomer: (_) => pending.future,
  );
  final deviceRepo = FakeCustomerDeviceRepository()
    ..onListByCustomer = (_) async => const Ok([]);

  return wrapWithProviders(
    customerRepository: customerRepo,
    customerDeviceRepository: deviceRepo,
    child: const CustomerDetailPage(customerId: 10),
  );
}

Widget _buildCustomerRegister() {
  final customerRepo = FakeCustomerRepository(
    onSearchCustomers: (_) async =>
        Ok(buildPage(const [], size: 15, totalElements: 0, last: true)),
  );
  return _customersRouterApp(
    customerRepository: customerRepo,
    routes: [
      _allCustomersRoute(),
      GoRoute(
        path: '/customer/register',
        name: CustomerRegisterPage.route,
        builder: (_, _) => const CustomerRegisterPage(),
      ),
    ],
  );
}

Widget _buildDuplicatesMerge() {
  final groups = makeRichDuplicateGroups();
  final deviceRepo = FakeCustomerDeviceRepository()
    ..onFindDuplicateCandidates = (_, _) async => Ok(
      buildPage(groups, size: 20, totalElements: groups.length, last: true),
    );

  return wrapWithProviders(
    customerDeviceRepository: deviceRepo,
    child: const DuplicateMergePage(),
  );
}

Widget _buildDuplicatesMergeEmpty() {
  final deviceRepo = FakeCustomerDeviceRepository()
    ..onFindDuplicateCandidates = (_, _) async =>
        Ok(buildPage(const [], size: 20, totalElements: 0, last: true));

  return wrapWithProviders(
    customerDeviceRepository: deviceRepo,
    child: const DuplicateMergePage(),
  );
}
