import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer/customer_lookup_item.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/technician/technician.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_picker.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/device_history_tab_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_controls.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/camera_permission_gate.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/qr_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/qr_scanner_page.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:go_router/go_router.dart';

import '../../support/fakes/fake_catalog_repository.dart';
import '../../support/fakes/fake_customer_repository.dart';
import '../../support/fakes/fake_photo_capture.dart';
import '../../support/fakes/fake_service_order_photo_repository.dart';
import '../../support/fakes/fake_service_order_repositories.dart';
import '../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../support/fixtures/device_statistics_fixture.dart';
import '../../support/fixtures/notification_template_fixture.dart';
import '../../support/fixtures/service_order_photo_list_fixture.dart';
import '../../support/fixtures/service_order_fixture.dart';
import '../visual_fixtures.dart';
import '../visual_harness.dart';

Map<String, VisualScenario> buildOsScenarios() => {
  'os_details': VisualScenario(
    builder: () => _buildOsDetails(includeFailedAutoNotification: false),
  ),
  'os_details__fotos': VisualScenario(
    builder: () => _buildOsDetails(includeFailedAutoNotification: false),
    afterPump: (tester) async {
      await cacheSyntheticPhotos(tester, [
        for (final id in const [101, 102, 103]) buildPhoto(id: id).thumbnailUrl,
      ]);
      final toggle = find.bySemanticsIdentifier('orderDetails.photos.toggle');
      if (toggle.evaluate().isNotEmpty) {
        await tester.ensureVisible(toggle);
        await tester.tap(toggle);
        await pumpFrames(tester);
      }
    },
  ),
  'os_details__tab_historico': VisualScenario(
    builder: () => _buildOsDetails(),
    afterPump: (tester) async {
      final tab = find.bySemanticsIdentifier('orderDetails.tab.deviceHistory');
      if (tab.evaluate().isNotEmpty) {
        await tester.ensureVisible(tab.first);
        await tester.tap(tab.first);
        await pumpFrames(tester);
      }
    },
  ),
  'os_details__tab_historico_expandido': VisualScenario(
    builder: () => _buildOsDetails(),
    afterPump: (tester) async {
      final tab = find
          .bySemanticsIdentifier('orderDetails.tab.deviceHistory')
          .first;
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await pumpFrames(tester);
      final card = find.byType(DeviceHistoryOrderCard).first;
      await tester.ensureVisible(card);
      await tester.tap(card);
      await pumpFrames(tester);
    },
  ),
  'os_details__tab_outros': VisualScenario(
    builder: () => _buildOsDetails(),
    afterPump: (tester) async {
      final tab = find.bySemanticsIdentifier('orderDetails.tab.otherDevices');
      if (tab.evaluate().isNotEmpty) {
        await tester.ensureVisible(tab.first);
        await tester.tap(tab.first);
        await pumpFrames(tester);
      }
    },
  ),
  'os_details__menu_acoes': VisualScenario(
    builder: () => _buildOsDetails(),
    mobileViewportOnly: true,
    afterPump: (tester) async {
      final menu = find.bySemanticsIdentifier('orderDetails.moreActions');
      if (menu.evaluate().isNotEmpty) {
        await tester.tap(menu);
        await pumpFrames(tester);
      }
    },
  ),
  'os_details__encerrada': VisualScenario(
    builder: () => _buildOsDetails(closed: true),
  ),
  'os_details__notificacao_falha': VisualScenario(
    builder: () => _buildOsDetails(includeFailedAutoNotification: true),
    afterPump: (tester) async {
      await cacheSyntheticPhotos(tester, [
        for (final id in const [101, 102, 103]) buildPhoto(id: id).thumbnailUrl,
      ]);
      // Abrir e fechar remonta a faixa com as fotos já no cache.
      final toggle = find.bySemanticsIdentifier('orderDetails.photos.toggle');
      for (var i = 0; i < 2 && toggle.evaluate().isNotEmpty; i++) {
        await tester.ensureVisible(toggle);
        await tester.tap(toggle);
        await pumpFrames(tester);
      }
    },
  ),
  'os_details__mais_detalhes': VisualScenario(
    builder: () => _buildOsDetails(),
    afterPump: (tester) async {
      final toggle = find.text('Mais detalhes da OS');
      if (toggle.evaluate().isNotEmpty) {
        await tester.ensureVisible(toggle.first);
        await tester.tap(toggle.first);
        await pumpFrames(tester);
      }
    },
  ),
  'os_details__edicao': VisualScenario(
    builder: () => _buildOsDetails(),
    afterPump: (tester) async {
      final edit = find.bySemanticsIdentifier('orderDetails.edit');
      if (edit.evaluate().isNotEmpty) {
        await tester.ensureVisible(edit.first);
        await tester.tap(edit.first);
        await pumpFrames(tester);
      }
    },
  ),
  'os_details__edit': VisualScenario(
    builder: () => _buildOsDetails(
      observation: '',
      technicians: [
        Technician(id: 3, name: 'Mariana Souza', number: '11999991111'),
        Technician(id: 4, name: 'Carlos Henrique', number: '11999992222'),
        Technician(id: 5, name: 'Rafael Mendes', number: '11999993333'),
      ],
    ),
    afterPump: (tester) async {
      final edit = find.bySemanticsIdentifier('orderDetails.edit');
      if (edit.evaluate().isNotEmpty) {
        await tester.ensureVisible(edit.first);
        await tester.tap(edit.first);
        await pumpFrames(tester);
      }
    },
  ),
  'os_details__snackbar_sucesso': VisualScenario(
    builder: () => _buildOsDetails(includeFailedAutoNotification: false),
    useSnackBarKey: true,
    mobileViewportOnly: true,
    afterPump: (tester) async {
      SnackBarUtil().showSuccess('Ordem de serviço atualizada com sucesso.');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
    },
  ),
  'os_list': const VisualScenario(builder: _buildOsList, fullApp: true),
  'os_list__empty': const VisualScenario(
    builder: _buildOsListEmpty,
    fullApp: true,
  ),
  'os_list__error': const VisualScenario(
    builder: _buildOsListError,
    fullApp: true,
  ),
  'os_list__filtros_ativos': const VisualScenario(
    builder: _buildOsListActiveFilters,
    fullApp: true,
  ),
  'os_list__rolada': VisualScenario(
    builder: _buildOsListLong,
    fullApp: true,
    afterPump: (tester) async {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
      await pumpFrames(tester);
    },
  ),
  'os_list__side_sheet_filtros': VisualScenario(
    builder: _buildOsList,
    fullApp: true,
    afterPump: (tester) async {
      final btn = find.byType(OrdersListAdvancedFiltersButton);
      if (btn.evaluate().isNotEmpty) {
        await tester.ensureVisible(btn.first);
        await tester.tap(btn.first);
        await pumpFrames(tester);
      }
    },
  ),
  'new_order__step_cliente': VisualScenario(
    builder: _buildNewOrderStep1,
    afterPump: (tester) async {
      final field = find.descendant(
        of: find.bySemanticsIdentifier('newOrder.customerSearch'),
        matching: find.byType(EditableText),
      );
      await tester.enterText(field, 'a');
      await pumpFrames(tester);
      // Mantém os resultados carregados e mostra a busca vazia, como no Stitch.
      tester.widget<EditableText>(field).controller.clear();
      FocusManager.instance.primaryFocus?.unfocus();
      await pumpFrames(tester);
    },
  ),
  'new_order__step_aparelho': const VisualScenario(
    builder: _buildNewOrderStep2,
  ),
  'new_order__step_os': const VisualScenario(builder: _buildNewOrderStep3),
  'new_order__revisao': const VisualScenario(builder: _buildNewOrderRevision),
  'new_order__cliente_sem_aparelhos': const VisualScenario(
    builder: _buildNewOrderNoDevices,
  ),
  'new_order__cadastro_cliente': VisualScenario(
    builder: _buildNewOrderStep1,
    afterPump: (tester) async {
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.toggleQuickCustomer'),
      );
      await pumpFrames(tester);
    },
  ),
  'new_order__cadastro_aparelho': VisualScenario(
    builder: _buildNewOrderStep2,
    afterPump: (tester) async {
      await tester.tap(
        find.bySemanticsIdentifier('newOrder.openNewDeviceForm'),
      );
      await pumpFrames(tester);
    },
  ),
  'new_order__clonar_aparelho': VisualScenario(
    builder: _buildNewOrderStep2,
    afterPump: (tester) async {
      await _tapVisibleInPage(
        tester,
        find.bySemanticsIdentifier('newOrder.cloneDevice.AP-0042'),
      );
    },
  ),
  'new_order__os_criada': VisualScenario(
    builder: _buildNewOrderStep3,
    afterPump: (tester) async {
      await tester.enterText(
        find.bySemanticsIdentifier('newOrder.problemInput'),
        'Não liga ao apertar o botão',
      );
      await _tapVisibleInPage(
        tester,
        find.bySemanticsIdentifier('newOrder.submitOrderButton'),
      );
    },
  ),
  'qr_scanner': const VisualScenario(builder: _buildQrScanner),
  'qr_scanner__invalido': const VisualScenario(builder: _buildQrScannerInvalid),
  'qr_scanner__sem_camera': const VisualScenario(
    builder: _buildQrScannerDenied,
  ),
  'qr_scanner__abrir_pelo_numero': VisualScenario(
    builder: _buildQrScanner,
    afterPump: (tester) async {
      await tester.tap(find.bySemanticsIdentifier('qrScanner.typeNumber'));
      await pumpFrames(tester);
    },
  ),
};

Widget _buildOsDetails({
  bool closed = false,
  bool includeFailedAutoNotification = true,
  String? observation,
  List<Technician>? technicians,
}) {
  final orderRepo = FakeServiceOrderRepository();
  orderRepo.onSearchAccessories = (_, _) async =>
      const Ok(AccessoriesResult(results: [], suggestions: []));
  orderRepo.onGetStatistics = () async => Ok(
    makeDeviceStatistics(
      operationalAlerts: const OperationalAlerts(
        averageRepairDaysByDeviceType: [
          AverageRepairDaysByDeviceType(
            deviceTypeId: 1,
            deviceTypeName: 'Notebook',
            averageDays: 8,
            sampleCount: 12,
          ),
        ],
      ),
    ),
  );
  orderRepo.onGetById = (_) async => Ok(
    makeRichOsDetails(
      closed: closed,
      includeFailedAutoNotification: includeFailedAutoNotification,
      observation: observation,
    ),
  );
  final photoRepo = FakeServiceOrderPhotoRepository(
    list: buildPhotoList(
      items: [
        buildPhoto(
          id: 101,
          category: PhotoCategory.entrada,
          technicianName: 'Mariana Souza',
          createdAt: DateTime.utc(2026, 12, 8, 14, 30),
        ),
        buildPhoto(
          id: 102,
          category: PhotoCategory.defeito,
          technicianName: 'Mariana Souza',
          createdAt: DateTime.utc(2026, 12, 8, 14, 30),
        ),
        buildPhoto(
          id: 103,
          category: PhotoCategory.pronto,
          technicianName: 'Mariana Souza',
          createdAt: DateTime.utc(2026, 12, 8, 14, 30),
        ),
      ],
      deletions: [
        buildDeletion(
          category: PhotoCategory.entrada,
          technicianName: 'Mariana Souza',
          deletedAt: DateTime.utc(2026, 12, 8, 15, 10),
        ),
      ],
    ),
  );

  return wrapWithProviders(
    serviceOrderRepository: orderRepo,
    serviceOrderPhotoRepository: photoRepo,
    catalogRepository: technicians == null
        ? null
        : FakeCatalogRepository(techniciansResult: Ok(technicians)),
    child: VisualRouteHost(
      routeName: ServiceOrderDetailsPage.route,
      child: ServiceOrderDetailsPage(
        orderId: 6,
        // Como no Android: habilita "Tirar foto" (só no layout mobile).
        photoCapture: PhotoCapture(
          picker: FakePhotoPicker(),
          compressor: PhotoCompressor(FakePhotoImageEncoder()),
        ),
      ),
    ),
  );
}

Widget _osListApp(
  FakeServiceOrderRepository orderRepo, {
  ServiceOrderQuery? initialQuery,
}) {
  return wrapWithProviders(
    serviceOrderRepository: orderRepo,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: WsTheme.light(disablePageTransitions: true),
      builder: visualAppBuilder,
      routerConfig: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            name: ServiceOrdersListPage.route,
            builder: (_, _) => ServiceOrdersListPage(
              initialQuery: initialQuery ?? const ServiceOrderQuery(size: 12),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _buildOsList() {
  final items = makeStitchOsListOrders();
  final orderRepo = FakeServiceOrderRepository()
    ..onList = (_) async =>
        Ok(buildPage(items, size: 12, totalElements: items.length, last: true));

  return _osListApp(orderRepo);
}

Widget _buildOsListLong() {
  final items = [for (var i = 0; i < 4; i++) ...makeStitchOsListOrders()];
  return _osListApp(
    FakeServiceOrderRepository()
      ..onList = (_) async => Ok(
        buildPage(items, size: 32, totalElements: items.length, last: true),
      ),
  );
}

Widget _buildOsListEmpty() {
  final orderRepo = FakeServiceOrderRepository()
    ..onList = (_) async =>
        Ok(buildPage(const [], size: 12, totalElements: 0, last: true));

  return _osListApp(orderRepo);
}

Widget _buildOsListError() {
  final orderRepo = FakeServiceOrderRepository()
    ..onList = (_) async => const Err(NetworkFailure());

  return _osListApp(orderRepo);
}

Widget _buildOsListActiveFilters() {
  final items = makeStitchOsListOrders().take(3).toList();
  final orderRepo = FakeServiceOrderRepository()
    ..onList = (_) async =>
        Ok(buildPage(items, size: 12, totalElements: items.length, last: true));

  return _osListApp(
    orderRepo,
    initialQuery: const ServiceOrderQuery(
      size: 12,
      status: [StatusEnum.ready],
      alert: ServiceOrderAlert.readyAwaitingPickup,
    ),
  );
}

Future<void> _tapVisibleInPage(WidgetTester tester, Finder target) async {
  await pumpFrames(tester, count: 20);
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.0);
  await pumpFrames(tester, count: 6);
  await tester.tap(target);
  await pumpFrames(tester);
}

FakeCustomerRepository _newOrderCustomerRepo() => FakeCustomerRepository(
  onGetCustomer: (_) async => Ok(
    CustomerModel(
      customerId: 10,
      name: 'Ana Beatriz Silva',
      createdAt: DateTime(2025, 4, 12),
      cpf: '15881399803',
      gender: 'F',
      phones: [
        PhoneModel(idCellphone: 1, number: '11999991111', main: true),
        PhoneModel(idCellphone: 2, number: '11998888333', main: false),
      ],
      customerDevices: const [],
    ),
  ),
);

CustomerDeviceOrderSummary _newOrderLastOrder({
  required int id,
  required StatusEnum status,
  required DateTime entryDate,
  DateTime? departureDate,
  required String summary,
  Money serviceValue = Money.zero,
}) {
  return CustomerDeviceOrderSummary(
    id: id,
    status: status,
    entryDate: entryDate,
    departureDate: departureDate,
    closedAt: departureDate,
    problem: summary,
    budget: summary,
    budgetFee: Money.zero,
    serviceValue: serviceValue,
    revision: false,
    urgency: false,
  );
}

List<CustomerDeviceSummary> _newOrderDevices() => [
  CustomerDeviceSummary(
    id: 501,
    code: 'AP-0042',
    customerId: 10,
    typeId: 1,
    typeName: 'Notebook',
    brandId: 1,
    brandName: 'Lenovo',
    modelId: 1,
    modelName: 'ThinkPad T14',
    colors: const [CustomerDeviceColor(id: 1, name: 'Preto')],
    serialNumber: 'PF3K92X1',
    physicalNotes: 'Leves riscos na tampa',
    orderCount: 3,
    lastOrder: _newOrderLastOrder(
      id: 6,
      status: StatusEnum.ready,
      entryDate: DateTime(2026, 12, 1, 20, 0),
      summary: 'Troca do teclado ABNT2',
      serviceValue: const Money.fromCents(28000),
    ),
    inWarranty: false,
    disposed: false,
    hasOpenOrder: true,
    openOrderId: 6,
    duplicateCandidateIds: const [],
  ),
  CustomerDeviceSummary(
    id: 504,
    code: 'AP-0044',
    customerId: 10,
    typeId: 2,
    typeName: 'Celular',
    brandId: 2,
    brandName: 'Apple',
    modelId: 2,
    modelName: 'iPhone 14',
    colors: const [CustomerDeviceColor(id: 2, name: 'Estelar')],
    serialNumber: 'G6TD9918Q1',
    orderCount: 1,
    lastOrder: _newOrderLastOrder(
      id: 2,
      status: StatusEnum.delivered,
      entryDate: DateTime(2026, 11, 20, 10, 0),
      departureDate: DateTime(2026, 11, 22, 16, 40),
      summary: 'Troca de conector de carga',
      serviceValue: const Money.fromCents(32000),
    ),
    inWarranty: false,
    disposed: false,
    hasOpenOrder: false,
    duplicateCandidateIds: const [],
  ),
  CustomerDeviceSummary(
    id: 502,
    code: 'AP-0043',
    customerId: 10,
    typeId: 3,
    typeName: 'Monitor',
    brandId: 3,
    brandName: 'LG',
    modelId: 3,
    modelName: 'UltraGear 27"',
    colors: const [CustomerDeviceColor(id: 1, name: 'Preto')],
    serialNumber: 'LG27-9901A',
    orderCount: 1,
    lastOrder: _newOrderLastOrder(
      id: 7,
      status: StatusEnum.disposed,
      entryDate: DateTime(2026, 11, 25, 9, 0),
      departureDate: DateTime(2026, 11, 27, 18, 0),
      summary: 'Painel danificado sem viabilidade de reparo',
    ),
    disposed: true,
    hasOpenOrder: false,
    duplicateCandidateIds: const [],
  ),
];

List<CustomerLookupItem> _newOrderLookupItems() => const [
  CustomerLookupItem(
    customerId: 10,
    name: 'Ana Beatriz Silva',
    cpf: '15881399803',
    primaryPhone: '11999991111',
    matchedBy: CustomerLookupMatch.customer,
  ),
  CustomerLookupItem(
    customerId: 11,
    name: 'Érica Conceição Araújo',
    cpf: '88447294072',
    primaryPhone: '11999995555',
    matchedBy: CustomerLookupMatch.customer,
  ),
  CustomerLookupItem(
    customerId: 13,
    name: 'Carlos Eduardo Rocha',
    cpf: '41255910344',
    primaryPhone: '11988882222',
    matchedBy: CustomerLookupMatch.customer,
  ),
];

FakeCustomerDeviceRepository _newOrderDeviceRepo() {
  final repo = FakeCustomerDeviceRepository();
  repo.onLookupCustomers = (_, _, _) async => Ok(
    buildPage(_newOrderLookupItems(), size: 20, totalElements: 3, last: true),
  );
  repo.onListByCustomer = (_) async => Ok(_newOrderDevices());
  return repo;
}

FakeServiceOrderRepository _newOrderRepo() {
  final repo = FakeServiceOrderRepository();
  repo.onGetStatistics = () async => Ok(
    makeDeviceStatistics(
      operationalAlerts: const OperationalAlerts(averageRepairDays: 8),
    ),
  );
  repo.onGetNotificationTemplate = (key) async =>
      Ok(buildNotificationTemplate(key: key, enabled: true));
  repo.onOpen = (input, _) async => Ok(buildServiceOrder(id: 2002));
  repo.onSearchAccessories = (_, _) async => const Ok(
    AccessoriesResult(
      results: [
        AccessoryItem(id: 1, name: 'Carregador'),
        AccessoryItem(id: 2, name: 'Cabo USB'),
        AccessoryItem(id: 3, name: 'Capa protetora'),
        AccessoryItem(id: 4, name: 'Caixa original'),
        AccessoryItem(id: 5, name: 'Controle remoto'),
        AccessoryItem(id: 6, name: 'Fonte de alimentação'),
      ],
      suggestions: [
        AccessoryItem(id: 1, name: 'Carregador'),
        AccessoryItem(id: 2, name: 'Cabo USB'),
        AccessoryItem(id: 3, name: 'Capa protetora'),
        AccessoryItem(id: 4, name: 'Caixa original'),
      ],
    ),
  );
  repo.onGetById = (_) async => Ok(
    buildServiceOrder(
      id: 6,
      status: StatusEnum.delivered,
      budget: 'Troca do teclado ABNT2',
      departureDate: DateTime(2026, 11, 24, 16, 0),
      warrantyDays: 90,
      entryDate: DateTime(2026, 12, 1, 9, 0),
    ),
  );
  return repo;
}

Widget _wrapNewOrder(Widget child) => wrapWithProviders(
  serviceOrderRepository: _newOrderRepo(),
  customerDeviceRepository: _newOrderDeviceRepo(),
  customerRepository: _newOrderCustomerRepo(),
  whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
  child: VisualRouteHost(routeName: NewServiceOrderPage.route, child: child),
);

FakeCustomerDeviceRepository _newOrderNoDevicesRepo() {
  final repo = FakeCustomerDeviceRepository();
  repo.onLookupCustomers = (_, _, _) async => Ok(
    buildPage(_newOrderLookupItems(), size: 20, totalElements: 3, last: true),
  );
  repo.onListByCustomer = (_) async => const Ok([]);
  return repo;
}

Widget _buildNewOrderNoDevices() => wrapWithProviders(
  serviceOrderRepository: _newOrderRepo(),
  customerDeviceRepository: _newOrderNoDevicesRepo(),
  customerRepository: _newOrderCustomerRepo(),
  whatsAppSessionRepository: FakeWhatsAppSessionRepository(),
  child: const VisualRouteHost(
    routeName: NewServiceOrderPage.route,
    child: NewServiceOrderPage(customerId: 10),
  ),
);

Widget _buildNewOrderStep1() => _wrapNewOrder(const NewServiceOrderPage());

Widget _buildNewOrderStep2() => _wrapNewOrder(
  const NewServiceOrderPage(customerId: 10, customerDeviceId: 504),
);

Widget _buildNewOrderStep3() => _wrapNewOrder(
  const NewServiceOrderPage(
    customerId: 10,
    customerDeviceId: 504,
    startAtOrderStep: true,
  ),
);

Widget _buildNewOrderRevision() => _wrapNewOrder(
  const NewServiceOrderPage(
    customerId: 10,
    customerDeviceId: 504,
    originOrderId: 842,
    startAtOrderStep: true,
  ),
);

Widget _buildQrScanner() => _qrScannerRoute(
  const QrScannerPage(
    cameraFactory: _VisualQrCamera.new,
    permissionGate: _VisualCameraPermissionGate(),
  ),
);

/// Leitor apontado para um QR que não é de uma OS.
Widget _buildQrScannerInvalid() => _qrScannerRoute(
  QrScannerPage(
    cameraFactory: () => _VisualQrCamera(code: 'https://example.com'),
    permissionGate: const _VisualCameraPermissionGate(),
  ),
);

Widget _buildQrScannerDenied() => _qrScannerRoute(
  const QrScannerPage(
    cameraFactory: _VisualQrCamera.new,
    permissionGate: _VisualCameraPermissionGate(CameraPermissionStatus.denied),
  ),
);

Widget _qrScannerRoute(QrScannerPage page) => wrapWithProviders(
  child: VisualRouteHost(routeName: QrScannerPage.route, child: page),
);

class _VisualQrCamera implements QrCamera {
  _VisualQrCamera({this.code});

  /// Código "lido" assim que a prévia aparece.
  final String? code;
  bool _emitted = false;
  final ValueNotifier<bool> _torchOn = ValueNotifier(false);

  @override
  ValueListenable<bool> get torchOn => _torchOn;

  @override
  Widget buildPreview({required ValueChanged<String> onCode}) {
    final code = this.code;
    if (code != null && !_emitted) {
      _emitted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => onCode(code));
    }
    return const ColoredBox(color: Colors.black);
  }

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> toggleTorch() async {
    _torchOn.value = !_torchOn.value;
  }

  @override
  Future<void> dispose() async {
    _torchOn.dispose();
  }
}

class _VisualCameraPermissionGate implements CameraPermissionGate {
  const _VisualCameraPermissionGate([
    this.status = CameraPermissionStatus.granted,
  ]);

  final CameraPermissionStatus status;

  @override
  Future<CameraPermissionStatus> check() async => status;

  @override
  Future<CameraPermissionStatus> request() async => status;

  @override
  Future<bool> openSettings() async => true;
}
