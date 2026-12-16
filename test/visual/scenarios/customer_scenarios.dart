import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_detail.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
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
      final bySemantics = find.bySemanticsIdentifier(
        'customerDetail.editCustomer',
      );
      final btn = bySemantics.evaluate().isNotEmpty
          ? bySemantics
          : find.text('Editar cliente');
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
      await _openCustomerRegister(tester);
      await _addSecondaryPhone(tester);
    },
  ),
  'customer_register__cnpj': VisualScenario(
    builder: _buildCustomerRegister,
    fullApp: true,
    afterPump: (tester) async {
      await _openCustomerRegister(tester);
      await _fillCustomerRegister(
        tester,
        name: 'Oficina Central Eletrônica LTDA',
        document: '11222333000181',
      );
    },
  ),
  'customer_register__erros': VisualScenario(
    builder: _buildCustomerRegister,
    fullApp: true,
    afterPump: (tester) async {
      await _openCustomerRegister(tester);
      await _fillCustomerRegister(
        tester,
        name: 'Maria',
        document: '11111111111',
        email: 'maria@',
        phone: '1199',
      );
      await _submitCustomerRegister(tester);
    },
  ),
  'customer_register__salvando': VisualScenario(
    builder: _buildCustomerRegister,
    fullApp: true,
    afterPump: (tester) async {
      await _openCustomerRegister(tester);
      await _fillCustomerRegister(
        tester,
        name: 'Oficina Central Eletrônica LTDA',
        document: '11222333000181',
        email: 'contato@oficinacentral.com.br',
        phone: '1133334444',
      );
      await _submitCustomerRegister(tester);
    },
  ),
  'duplicates_merge': const VisualScenario(
    builder: _buildDuplicatesMerge,
    afterPump: _uncheckLastAbsorbOption,
  ),
  'duplicates_merge__empty': const VisualScenario(
    builder: _buildDuplicatesMergeEmpty,
  ),
  'duplicates_merge__unificado': const VisualScenario(
    builder: _buildDuplicatesMergeUnified,
    afterPump: _showUnifiedGroup,
  ),
  'duplicates_merge__pulado': const VisualScenario(
    builder: _buildDuplicatesMergeSkipped,
    afterPump: _showSkippedGroup,
  ),
  'duplicates_merge__erro': const VisualScenario(
    builder: _buildDuplicatesMergeError,
    afterPump: _showMergeError,
  ),
  'duplicates_merge__filtro_sem_resultado': const VisualScenario(
    builder: _buildDuplicatesMergeFilterEmpty,
    afterPump: _showFilterEmpty,
  ),
  'duplicates_merge__fila_vazia': const VisualScenario(
    builder: _buildDuplicatesMergeQueueEmpty,
    afterPump: _showQueueEmpty,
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
    builder: visualAppBuilder,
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
      builder: visualAppBuilder,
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
    child: const VisualRouteHost(
      routeName: CustomerDetailPage.route,
      child: CustomerDetailPage(customerId: 10),
    ),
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
    child: const VisualRouteHost(
      routeName: CustomerDetailPage.route,
      child: CustomerDetailPage(customerId: 12),
    ),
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
    child: const VisualRouteHost(
      routeName: CustomerDetailPage.route,
      child: CustomerDetailPage(customerId: 10),
    ),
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
    child: const VisualRouteHost(
      routeName: CustomerDetailPage.route,
      child: CustomerDetailPage(customerId: 10),
    ),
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
    child: const VisualRouteHost(
      routeName: CustomerDetailPage.route,
      child: CustomerDetailPage(customerId: 10),
    ),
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
    child: const VisualRouteHost(
      routeName: CustomerDetailPage.route,
      child: CustomerDetailPage(customerId: 10),
    ),
  );
}

Future<void> _openCustomerRegister(WidgetTester tester) async {
  final listContext = tester.element(find.byType(AllCustomersPage));
  unawaited(GoRouter.of(listContext).pushNamed(CustomerRegisterPage.route));
  await pumpFrames(tester);
}

Future<void> _enterField(
  WidgetTester tester,
  String identifier,
  String text,
) async {
  final field = find.descendant(
    of: find.bySemanticsIdentifier(identifier),
    matching: find.byType(EditableText),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
}

Future<void> _addSecondaryPhone(WidgetTester tester) async {
  final addButton = find.bySemanticsIdentifier('secondaryPhone.add');
  await tester.ensureVisible(addButton);
  await tester.tap(addButton);
  await pumpFrames(tester);
  await _enterField(tester, 'secondaryPhone.0.name', 'Trabalho');
  await _enterField(tester, 'secondaryPhone.0.number', '1133334444');
  FocusManager.instance.primaryFocus?.unfocus();
  await pumpFrames(tester);
}

Future<void> _fillCustomerRegister(
  WidgetTester tester, {
  required String name,
  required String document,
  String email = '',
  String phone = '',
}) async {
  await _enterField(tester, 'customerRegister.name', name);
  await _enterField(tester, 'customerRegister.cpf', document);
  await _enterField(tester, 'customerRegister.email', email);
  await _enterField(tester, 'customerRegister.mainPhone', phone);
  FocusManager.instance.primaryFocus?.unfocus();
  await pumpFrames(tester);
}

Future<void> _submitCustomerRegister(WidgetTester tester) async {
  final submit = find.bySemanticsIdentifier('customerRegister.submit');
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await pumpFrames(tester);
}

Widget _buildCustomerRegister() {
  final customerRepo = FakeCustomerRepository(
    // "Cadastrar" não termina: mantém o estado "Cadastrando..." na captura.
    onCreateCustomer: (_) => Completer<Result<CustomerModel>>().future,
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

Widget _wrapDuplicatesWith(FakeCustomerDeviceRepository deviceRepo) {
  return wrapWithProviders(
    customerDeviceRepository: deviceRepo,
    child: const VisualRouteHost(
      routeName: DuplicateMergePage.route,
      child: DuplicateMergePage(),
    ),
  );
}

Widget _buildDuplicatesMerge() {
  final groups = _makeStitchDuplicateGroups();
  final deviceRepo = FakeCustomerDeviceRepository();
  deviceRepo.onFindDuplicateCandidates = (page, size) async {
    if (page > 0) {
      return Ok(
        buildPage(
          const [],
          page: page,
          size: size,
          totalElements: groups.length,
          last: true,
        ),
      );
    }
    return Ok(
      buildPage(
        groups,
        page: page,
        size: size,
        totalElements: groups.length,
        last: false,
      ),
    );
  };
  return _wrapDuplicatesWith(deviceRepo);
}

Widget _buildDuplicatesMergeEmpty() {
  final deviceRepo = FakeCustomerDeviceRepository()
    ..onFindDuplicateCandidates = (_, _) async =>
        Ok(buildPage(const [], size: 20, totalElements: 0, last: true));
  return _wrapDuplicatesWith(deviceRepo);
}

Widget _buildDuplicatesMergeUnified() {
  final groups = _makeStitchDuplicateGroups().take(1).toList();
  final deviceRepo = FakeCustomerDeviceRepository();
  deviceRepo.onFindDuplicateCandidates = (_, _) async =>
      Ok(buildPage(groups, size: 20, totalElements: groups.length, last: true));
  deviceRepo.onMerge = (targetId, _) async =>
      Ok(buildCustomerDeviceDetail(id: targetId));
  return _wrapDuplicatesWith(deviceRepo);
}

Widget _buildDuplicatesMergeSkipped() {
  final groups = _makeStitchDuplicateGroups().take(1).toList();
  final deviceRepo = FakeCustomerDeviceRepository()
    ..onFindDuplicateCandidates = (_, _) async => Ok(
      buildPage(groups, size: 20, totalElements: groups.length, last: true),
    );
  return _wrapDuplicatesWith(deviceRepo);
}

Widget _buildDuplicatesMergeError() {
  final groups = _makeStitchDuplicateGroups().take(1).toList();
  final deviceRepo = FakeCustomerDeviceRepository();
  deviceRepo.onFindDuplicateCandidates = (_, _) async =>
      Ok(buildPage(groups, size: 20, totalElements: groups.length, last: true));
  deviceRepo.onMerge = (_, _) async =>
      const Err<CustomerDeviceDetail>(NetworkFailure());
  return _wrapDuplicatesWith(deviceRepo);
}

Widget _buildDuplicatesMergeFilterEmpty() {
  final groups = _makeStitchDuplicateGroups().take(2).toList();
  final deviceRepo = FakeCustomerDeviceRepository()
    ..onFindDuplicateCandidates = (_, _) async => Ok(
      buildPage(groups, size: 20, totalElements: groups.length, last: true),
    );
  return _wrapDuplicatesWith(deviceRepo);
}

Widget _buildDuplicatesMergeQueueEmpty() {
  final groups = _makeStitchDuplicateGroups();
  final deviceRepo = FakeCustomerDeviceRepository();
  deviceRepo.onFindDuplicateCandidates = (_, _) async =>
      Ok(buildPage(groups, size: 20, totalElements: groups.length, last: true));
  deviceRepo.onMerge = (targetId, _) async =>
      Ok(buildCustomerDeviceDetail(id: targetId));
  return _wrapDuplicatesWith(deviceRepo);
}

Future<void> _scrollPageToTop(WidgetTester tester) async {
  for (final element in find.byType(Scrollable).evaluate()) {
    final state = (element as StatefulElement).state;
    if (state is ScrollableState &&
        state.position.axis == Axis.vertical &&
        state.position.hasPixels) {
      state.position.jumpTo(0);
    }
  }
  await pumpFrames(tester);
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await pumpFrames(tester, count: 2);
  await tester.tap(finder);
  await pumpFrames(tester, count: 12);
}

Future<void> _uncheckLastAbsorbOption(WidgetTester tester) async {
  await _tapVisible(
    tester,
    find.bySemanticsIdentifier('duplicates.group.12-702_705_709.absorb.709'),
  );
  await _scrollPageToTop(tester);
}

Future<void> _showUnifiedGroup(WidgetTester tester) async {
  await _tapVisible(
    tester,
    find.bySemanticsIdentifier('duplicates.group.10-501_504.merge'),
  );
  await _tapVisible(
    tester,
    find.bySemanticsIdentifier('duplicates.dialog.10-501_504.confirm'),
  );
  await _tapVisible(
    tester,
    find.bySemanticsIdentifier('duplicates.filter.merged'),
  );
  await _scrollPageToTop(tester);
}

Future<void> _showSkippedGroup(WidgetTester tester) async {
  await _tapVisible(
    tester,
    find.bySemanticsIdentifier('duplicates.group.10-501_504.skip'),
  );
  await _tapVisible(
    tester,
    find.bySemanticsIdentifier('duplicates.filter.skipped'),
  );
  await _scrollPageToTop(tester);
}

Future<void> _showMergeError(WidgetTester tester) async {
  await _tapVisible(
    tester,
    find.bySemanticsIdentifier('duplicates.group.10-501_504.merge'),
  );
  await _tapVisible(
    tester,
    find.bySemanticsIdentifier('duplicates.dialog.10-501_504.confirm'),
  );
  await _scrollPageToTop(tester);
}

Future<void> _showFilterEmpty(WidgetTester tester) async {
  await _tapVisible(
    tester,
    find.bySemanticsIdentifier('duplicates.filter.skipped'),
  );
  await _scrollPageToTop(tester);
}

Future<void> _showQueueEmpty(WidgetTester tester) async {
  for (final key in const ['10-501_504', '11-601_602', '12-702_705_709']) {
    await _tapVisible(
      tester,
      find.bySemanticsIdentifier('duplicates.group.$key.merge'),
    );
    await _tapVisible(
      tester,
      find.bySemanticsIdentifier('duplicates.dialog.$key.confirm'),
    );
  }
  await _tapVisible(
    tester,
    find.bySemanticsIdentifier('duplicates.group.13-801_802.skip'),
  );
  await _scrollPageToTop(tester);
}

CustomerDeviceOrderSummary _duplicateOrder({
  required int id,
  required StatusEnum status,
  required DateTime entryDate,
  DateTime? departureDate,
  required String problem,
  int serviceCents = 0,
  int budgetFeeCents = 0,
  bool urgency = false,
  bool revision = false,
}) {
  return CustomerDeviceOrderSummary(
    id: id,
    status: status,
    entryDate: entryDate,
    departureDate: departureDate,
    closedAt: departureDate,
    problem: problem,
    budgetFee: Money.fromCents(budgetFeeCents),
    serviceValue: Money.fromCents(serviceCents),
    revision: revision,
    urgency: urgency,
  );
}

/// Massa fiel à tela "Unificação de Aparelhos Duplicados" do Stitch:
/// 4 grupos pendentes (3 na página 1, incluindo um com 3 aparelhos).
List<DuplicateCandidateGroup> _makeStitchDuplicateGroups() {
  const preto = [CustomerDeviceColor(id: 1, name: 'Preto')];
  const inox = [CustomerDeviceColor(id: 2, name: 'Inox')];
  const branco = [CustomerDeviceColor(id: 3, name: 'Branco')];
  const prata = [CustomerDeviceColor(id: 4, name: 'Prata')];
  return [
    DuplicateCandidateGroup(
      customerId: 10,
      customerName: 'Maria Fernanda Silva',
      typeName: 'Televisor',
      brandName: 'Samsung',
      modelName: 'UN50AU7700',
      colors: preto,
      devices: [
        buildCustomerDeviceSummary(
          id: 501,
          customerId: 10,
          typeId: 1,
          typeName: 'Televisor',
          brandId: 1,
          brandName: 'Samsung',
          modelId: 1,
          modelName: 'UN50AU7700',
          colors: preto,
          label: 'Sala',
          serialNumber: 'SN-TV-998877',
          orderCount: 3,
          lastOrder: _duplicateOrder(
            id: 1001,
            status: StatusEnum.ready,
            entryDate: DateTime(2026, 11, 20),
            problem: 'Não liga após queda de energia',
            serviceCents: 28000,
            budgetFeeCents: 5000,
            urgency: true,
          ),
          duplicateCandidateIds: const [504],
        ),
        buildCustomerDeviceSummary(
          id: 504,
          customerId: 10,
          typeId: 1,
          typeName: 'Televisor',
          brandId: 1,
          brandName: 'Samsung',
          modelId: 1,
          modelName: 'UN50AU7700',
          colors: preto,
          label: 'Quarto',
          orderCount: 1,
          lastOrder: _duplicateOrder(
            id: 842,
            status: StatusEnum.delivered,
            entryDate: DateTime(2026, 3, 10),
            departureDate: DateTime(2026, 3, 14, 17),
            problem: 'Atualização de firmware',
            serviceCents: 12000,
          ),
          duplicateCandidateIds: const [501],
        ),
      ],
    ),
    DuplicateCandidateGroup(
      customerId: 11,
      customerName: 'João Pedro Pereira',
      typeName: 'Micro-ondas',
      brandName: 'Electrolux',
      modelName: 'ME41X',
      colors: inox,
      devices: [
        buildCustomerDeviceSummary(
          id: 601,
          customerId: 11,
          typeId: 2,
          typeName: 'Micro-ondas',
          brandId: 2,
          brandName: 'Electrolux',
          modelId: 2,
          modelName: 'ME41X',
          colors: inox,
          orderCount: 2,
          lastOrder: _duplicateOrder(
            id: 950,
            status: StatusEnum.inProgress,
            entryDate: DateTime(2026, 11, 15, 10, 30),
            problem: 'Não esquenta',
            serviceCents: 18000,
          ),
          duplicateCandidateIds: const [602],
        ),
        buildCustomerDeviceSummary(
          id: 602,
          customerId: 11,
          typeId: 2,
          typeName: 'Micro-ondas',
          brandId: 2,
          brandName: 'Electrolux',
          modelId: 2,
          modelName: 'ME41X',
          colors: inox,
          orderCount: 1,
          lastOrder: _duplicateOrder(
            id: 610,
            status: StatusEnum.delivered,
            entryDate: DateTime(2026, 5, 2, 9),
            departureDate: DateTime(2026, 5, 4, 16),
            problem: 'Prato não gira',
            serviceCents: 9000,
          ),
          duplicateCandidateIds: const [601],
        ),
      ],
    ),
    DuplicateCandidateGroup(
      customerId: 12,
      customerName: 'Carlos Eduardo Lima',
      typeName: 'Ventilador',
      brandName: 'Arno',
      modelName: 'VE40',
      colors: branco,
      devices: [
        buildCustomerDeviceSummary(
          id: 702,
          customerId: 12,
          typeId: 3,
          typeName: 'Ventilador',
          brandId: 3,
          brandName: 'Arno',
          modelId: 3,
          modelName: 'VE40',
          colors: branco,
          orderCount: 2,
          lastOrder: _duplicateOrder(
            id: 988,
            status: StatusEnum.ready,
            entryDate: DateTime(2026, 11, 18, 14),
            problem: 'Motor travado e ruído forte',
            serviceCents: 14000,
          ),
          duplicateCandidateIds: const [705, 709],
        ),
        buildCustomerDeviceSummary(
          id: 705,
          customerId: 12,
          typeId: 3,
          typeName: 'Ventilador',
          brandId: 3,
          brandName: 'Arno',
          modelId: 3,
          modelName: 'VE40',
          colors: branco,
          orderCount: 1,
          lastOrder: _duplicateOrder(
            id: 871,
            status: StatusEnum.delivered,
            entryDate: DateTime(2026, 7, 10, 9, 15),
            departureDate: DateTime(2026, 7, 11, 15, 30),
            problem: 'Troca do capacitor de partida',
            serviceCents: 8500,
          ),
          duplicateCandidateIds: const [702, 709],
        ),
        buildCustomerDeviceSummary(
          id: 709,
          customerId: 12,
          typeId: 3,
          typeName: 'Ventilador',
          brandId: 3,
          brandName: 'Arno',
          modelId: 3,
          modelName: 'VE40',
          colors: branco,
          orderCount: 1,
          lastOrder: _duplicateOrder(
            id: 720,
            status: StatusEnum.delivered,
            entryDate: DateTime(2026, 3, 22, 11),
            departureDate: DateTime(2026, 3, 23, 17, 45),
            problem: 'Substituição da hélice quebrada',
            serviceCents: 6500,
          ),
          duplicateCandidateIds: const [702, 705],
        ),
      ],
    ),
    DuplicateCandidateGroup(
      customerId: 13,
      customerName: 'Ana Clara Costa',
      typeName: 'Notebook',
      brandName: 'Dell',
      modelName: 'Inspiron 15',
      colors: prata,
      devices: [
        buildCustomerDeviceSummary(
          id: 801,
          customerId: 13,
          typeId: 4,
          typeName: 'Notebook',
          brandId: 4,
          brandName: 'Dell',
          modelId: 4,
          modelName: 'Inspiron 15',
          colors: prata,
          orderCount: 1,
          lastOrder: _duplicateOrder(
            id: 1002,
            status: StatusEnum.newDevice,
            entryDate: DateTime(2026, 12, 1, 8, 30),
            problem: 'Não carrega',
            serviceCents: 25000,
          ),
          duplicateCandidateIds: const [802],
        ),
        buildCustomerDeviceSummary(
          id: 802,
          customerId: 13,
          typeId: 4,
          typeName: 'Notebook',
          brandId: 4,
          brandName: 'Dell',
          modelId: 4,
          modelName: 'Inspiron 15',
          colors: prata,
          orderCount: 1,
          lastOrder: _duplicateOrder(
            id: 999,
            status: StatusEnum.delivered,
            entryDate: DateTime(2026, 4, 2, 13),
            departureDate: DateTime(2026, 4, 5, 11),
            problem: 'Tela piscando',
            serviceCents: 15000,
          ),
          duplicateCandidateIds: const [801],
        ),
      ],
    ),
  ];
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
