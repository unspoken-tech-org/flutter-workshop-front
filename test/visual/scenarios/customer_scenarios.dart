import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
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
import '../../support/fixtures/customer_fixture.dart';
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
  'customer_detail__cnpj': const VisualScenario(
    builder: _buildCustomerDetailCnpj,
  ),
  'customer_detail__historico': const VisualScenario(
    builder: _buildCustomerDetailHistory,
    afterPump: _expandFirstDeviceHistory,
  ),
  'customer_detail__erro_unificar': const VisualScenario(
    builder: _buildCustomerDetailMergeError,
    afterPump: _triggerMergeError,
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
    ..onListByCustomer = (_) async => Ok(_customerDetailDevices());

  return wrapWithProviders(
    customerRepository: customerRepo,
    customerDeviceRepository: deviceRepo,
    child: const CustomerDetailPage(customerId: 10),
  );
}

Widget _buildCustomerDetailCnpj() {
  final customerRepo = FakeCustomerRepository(
    onGetCustomer: (_) async => Ok(
      makeCustomerModel(
        customerId: 12,
        name: 'Oficina Central Eletrônica LTDA',
        cpf: '11222333000181',
        gender: '',
        email: 'contato@oficinacentral.com.br',
        notes: 'Cliente corporativo — emite NF-e.',
        phones: [
          PhoneModel(
            idCellphone: 1,
            number: '1133334444',
            main: true,
            name: 'Principal',
          ),
          PhoneModel(
            idCellphone: 2,
            number: '11988887777',
            main: false,
            name: 'Financeiro',
          ),
        ],
      ),
    ),
  );
  final deviceRepo = FakeCustomerDeviceRepository()
    ..onListByCustomer = (_) async => Ok(_customerDetailDevices());

  return wrapWithProviders(
    customerRepository: customerRepo,
    customerDeviceRepository: deviceRepo,
    child: const CustomerDetailPage(customerId: 12),
  );
}

Widget _buildCustomerDetailHistory() {
  final customerRepo = FakeCustomerRepository(
    onGetCustomer: (_) async => Ok(makeRichCustomerDetail()),
  );
  final orders = <CustomerDeviceOrderSummary>[
    CustomerDeviceOrderSummary(
      id: 1001,
      status: StatusEnum.ready,
      entryDate: DateTime(2026, 11, 20, 0, 0),
      problem: 'Não liga após queda de energia',
      budgetFee: const Money.fromCents(5000),
      serviceValue: const Money.fromCents(30000),
      revision: false,
      urgency: true,
    ),
    CustomerDeviceOrderSummary(
      id: 912,
      status: StatusEnum.delivered,
      entryDate: DateTime(2026, 8, 12, 9, 0),
      departureDate: DateTime(2026, 8, 14, 17, 0),
      problem: 'Troca de barra de LED',
      budgetFee: Money.zero,
      serviceValue: const Money.fromCents(42000),
      revision: false,
      urgency: false,
      inWarranty: true,
      warrantyDays: 90,
    ),
    CustomerDeviceOrderSummary(
      id: 755,
      status: StatusEnum.delivered,
      entryDate: DateTime(2026, 2, 4, 10, 0),
      departureDate: DateTime(2026, 2, 6, 16, 30),
      problem: 'Limpeza de placa fonte',
      budgetFee: Money.zero,
      serviceValue: const Money.fromCents(18000),
      revision: false,
      urgency: false,
    ),
  ];
  final deviceRepo = FakeCustomerDeviceRepository();
  deviceRepo.onListByCustomer = (_) async => Ok(_customerDetailDevices());
  deviceRepo.onGetById = (int id) async => Ok(
    buildCustomerDeviceDetail(
      id: id,
      customerName: 'Maria Fernanda Silva',
      orders: orders,
    ),
  );

  return wrapWithProviders(
    customerRepository: customerRepo,
    customerDeviceRepository: deviceRepo,
    child: const CustomerDetailPage(customerId: 10),
  );
}

Future<void> _expandFirstDeviceHistory(WidgetTester tester) async {
  final toggle = find.bySemanticsIdentifier(
    'customerDetail.device.AP-501.toggleExpand',
  );
  if (toggle.evaluate().isEmpty) return;
  await tester.ensureVisible(toggle.first);
  await tester.tap(toggle.first);
  await pumpFrames(tester);
}

Widget _buildCustomerDetailMergeError() {
  final customerRepo = FakeCustomerRepository(
    onGetCustomer: (_) async => Ok(makeRichCustomerDetail()),
  );
  final deviceRepo = FakeCustomerDeviceRepository();
  deviceRepo.onListByCustomer = (_) async => Ok(_customerDetailDevices());
  deviceRepo.onGetById = (int id) async =>
      Ok(buildCustomerDeviceDetail(id: id));
  deviceRepo.onMerge = (_, _) async =>
      const Err(ServerFailure(statusCode: 502, shownGlobally: true));

  return wrapWithProviders(
    customerRepository: customerRepo,
    customerDeviceRepository: deviceRepo,
    child: const CustomerDetailPage(customerId: 10),
  );
}

Future<void> _triggerMergeError(WidgetTester tester) async {
  final chip = find.bySemanticsIdentifier('customerDetail.duplicatesChip');
  if (chip.evaluate().isEmpty) return;
  await tester.ensureVisible(chip.first);
  await tester.tap(chip.first);
  await pumpFrames(tester);
  final unify = find.bySemanticsIdentifier('customerDetail.unifyButton.AP-501');
  await tester.tap(unify.first);
  await pumpFrames(tester);
  await tester.tap(
    find.bySemanticsIdentifier('customerDetail.unifyConfirm').first,
  );
  await pumpFrames(tester);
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

CustomerDeviceSummary _copyDeviceForDetail(
  CustomerDeviceSummary device, {
  DateTime? warrantyUntil,
  bool? inWarranty,
  CustomerDeviceOrderSummary? lastOrder,
}) {
  return CustomerDeviceSummary(
    id: device.id,
    code: device.code,
    customerId: device.customerId,
    typeId: device.typeId,
    typeName: device.typeName,
    brandId: device.brandId,
    brandName: device.brandName,
    modelId: device.modelId,
    modelName: device.modelName,
    colors: device.colors,
    label: device.label,
    serialNumber: device.serialNumber,
    physicalNotes: device.physicalNotes,
    orderCount: device.orderCount,
    lastOrder: lastOrder ?? device.lastOrder,
    warrantyUntil: warrantyUntil ?? device.warrantyUntil,
    inWarranty: inWarranty ?? device.inWarranty,
    disposed: device.disposed,
    hasOpenOrder: device.hasOpenOrder,
    openOrderId: device.openOrderId,
    duplicateCandidateIds: device.duplicateCandidateIds,
  );
}

List<CustomerDeviceSummary> _customerDetailDevices() {
  final devices = makeRichCustomerDevices();
  final first = _copyDeviceForDetail(
    devices[0],
    lastOrder: CustomerDeviceOrderSummary(
      id: 1001,
      status: StatusEnum.ready,
      entryDate: DateTime(2026, 11, 20),
      problem: 'Não liga após queda de energia',
      budgetFee: const Money.fromCents(5000),
      serviceValue: const Money.fromCents(30000),
      revision: false,
      urgency: true,
      warrantyDays: 90,
      warrantyUntil: DateTime(2027, 2, 22),
      inWarranty: true,
      technicianName: 'Carlos',
    ),
  );
  final second = _copyDeviceForDetail(
    devices[1],
    warrantyUntil: DateTime(2026, 6, 14),
    inWarranty: false,
    lastOrder: CustomerDeviceOrderSummary(
      id: 842,
      status: StatusEnum.delivered,
      entryDate: DateTime(2026, 3, 10),
      departureDate: DateTime(2026, 3, 14),
      closedAt: DateTime(2026, 3, 14),
      problem: 'Atualização de firmware',
      budgetFee: Money.zero,
      serviceValue: const Money.fromCents(15000),
      revision: false,
      urgency: false,
      technicianName: 'Carlos',
    ),
  );
  return [first, second, devices[2]];
}
