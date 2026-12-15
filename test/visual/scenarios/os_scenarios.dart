import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/device_history_tab_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_controls.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/camera_permission_gate.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/qr_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/qr_scanner_page.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';

import '../../support/fakes/fake_customer_repository.dart';
import '../../support/fakes/fake_service_order_photo_repository.dart';
import '../../support/fakes/fake_service_order_repositories.dart';
import '../../support/fixtures/device_statistics_fixture.dart';
import '../../support/fixtures/service_order_photo_list_fixture.dart';
import '../../support/fixtures/service_order_fixture.dart';
import '../visual_fixtures.dart';
import '../visual_harness.dart';

Map<String, VisualScenario> buildOsScenarios() => {
  'os_details': VisualScenario(builder: () => _buildOsDetails()),
  'os_details__tab_historico': VisualScenario(
    builder: () => _buildOsDetails(),
    afterPump: (tester) async {
      final tab = find.text('Histórico do Aparelho');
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
      final tab = find.text('Histórico do Aparelho').first;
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
      final tab = find.text('Outros Aparelhos');
      if (tab.evaluate().isNotEmpty) {
        await tester.ensureVisible(tab.first);
        await tester.tap(tab.first);
        await pumpFrames(tester);
      }
    },
  ),
  'os_details__encerrada': VisualScenario(
    builder: () => _buildOsDetails(closed: true),
  ),
  'os_details__notificacao_falha': VisualScenario(
    builder: () => _buildOsDetails(includeFailedAutoNotification: true),
  ),
  'os_details__snackbar_sucesso': VisualScenario(
    builder: () => _buildOsDetails(),
    useSnackBarKey: true,
    afterPump: (tester) async {
      SnackBarUtil().showSuccess('Ordem de serviço atualizada com sucesso.');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
    },
  ),
  'os_list': const VisualScenario(builder: _buildOsList),
  'os_list__empty': const VisualScenario(builder: _buildOsListEmpty),
  'os_list__filtros_ativos': const VisualScenario(
    builder: _buildOsListActiveFilters,
  ),
  'os_list__rolada': VisualScenario(
    builder: _buildOsListLong,
    afterPump: (tester) async {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -420));
      await pumpFrames(tester);
    },
  ),
  'os_list__side_sheet_filtros': VisualScenario(
    builder: _buildOsList,
    afterPump: (tester) async {
      final btn = find.byType(OrdersListAdvancedFiltersButton);
      if (btn.evaluate().isNotEmpty) {
        await tester.ensureVisible(btn.first);
        await tester.tap(btn.first);
        await pumpFrames(tester);
      }
    },
  ),
  'new_order__step_cliente': const VisualScenario(builder: _buildNewOrderStep1),
  'new_order__step_aparelho': const VisualScenario(
    builder: _buildNewOrderStep2,
  ),
  'new_order__step_os': const VisualScenario(builder: _buildNewOrderStep3),
  'new_order__revisao': const VisualScenario(builder: _buildNewOrderRevision),
  'qr_scanner': const VisualScenario(builder: _buildQrScanner),
};

Widget _buildOsDetails({
  bool closed = false,
  bool includeFailedAutoNotification = true,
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
    child: const ServiceOrderDetailsPage(orderId: 6),
  );
}

Widget _buildOsList() {
  final items = makeStitchOsListOrders();
  final orderRepo = FakeServiceOrderRepository()
    ..onList = (_) async =>
        Ok(buildPage(items, size: 12, totalElements: items.length, last: true));

  return wrapWithProviders(
    serviceOrderRepository: orderRepo,
    child: const ServiceOrdersListPage(),
  );
}

Widget _buildOsListLong() {
  final items = [for (var i = 0; i < 4; i++) ...makeStitchOsListOrders()];
  return wrapWithProviders(
    serviceOrderRepository: FakeServiceOrderRepository()
      ..onList = (_) async => Ok(
        buildPage(items, size: 32, totalElements: items.length, last: true),
      ),
    child: const ServiceOrdersListPage(),
  );
}

Widget _buildOsListEmpty() {
  final orderRepo = FakeServiceOrderRepository()
    ..onList = (_) async =>
        Ok(buildPage(const [], size: 12, totalElements: 0, last: true));

  return wrapWithProviders(
    serviceOrderRepository: orderRepo,
    child: const ServiceOrdersListPage(),
  );
}

Widget _buildOsListActiveFilters() {
  final items = makeStitchOsListOrders().take(3).toList();
  final orderRepo = FakeServiceOrderRepository()
    ..onList = (_) async =>
        Ok(buildPage(items, size: 12, totalElements: items.length, last: true));

  return wrapWithProviders(
    serviceOrderRepository: orderRepo,
    child: const ServiceOrdersListPage(
      initialQuery: ServiceOrderQuery(
        size: 12,
        status: [StatusEnum.ready],
        alert: ServiceOrderAlert.readyAwaitingPickup,
      ),
    ),
  );
}

FakeCustomerRepository _newOrderCustomerRepo() => FakeCustomerRepository(
  onGetCustomer: (_) async => Ok(makeRichCustomerDetail()),
);

FakeCustomerDeviceRepository _newOrderDeviceRepo() {
  final repo = FakeCustomerDeviceRepository();
  repo.onLookupCustomers = (_, _, _) async => Ok(
    buildPage(
      makeRichCustomerLookupItems(),
      size: 20,
      totalElements: 3,
      last: true,
    ),
  );
  repo.onListByCustomer = (_) async => Ok(makeRichCustomerDevices());
  return repo;
}

FakeServiceOrderRepository _newOrderRepo() {
  final repo = FakeServiceOrderRepository();
  repo.onGetStatistics = () async => Ok(makeRichDashboardStatistics());
  repo.onSearchAccessories = (_, _) async => const Ok(
    AccessoriesResult(
      results: [
        AccessoryItem(id: 1, name: 'Cabo de força'),
        AccessoryItem(id: 2, name: 'Controle remoto'),
        AccessoryItem(id: 3, name: 'Fonte externa'),
      ],
      suggestions: [
        AccessoryItem(id: 1, name: 'Cabo de força'),
        AccessoryItem(id: 2, name: 'Controle remoto'),
      ],
    ),
  );
  repo.onGetById = (_) async => Ok(makeRichOsDetails(closed: true));
  return repo;
}

Widget _buildNewOrderStep1() => wrapWithProviders(
  serviceOrderRepository: _newOrderRepo(),
  customerDeviceRepository: _newOrderDeviceRepo(),
  customerRepository: _newOrderCustomerRepo(),
  child: const NewServiceOrderPage(),
);

Widget _buildNewOrderStep2() => wrapWithProviders(
  serviceOrderRepository: _newOrderRepo(),
  customerDeviceRepository: _newOrderDeviceRepo(),
  customerRepository: _newOrderCustomerRepo(),
  child: const NewServiceOrderPage(customerId: 10),
);

Widget _buildNewOrderStep3() => wrapWithProviders(
  serviceOrderRepository: _newOrderRepo(),
  customerDeviceRepository: _newOrderDeviceRepo(),
  customerRepository: _newOrderCustomerRepo(),
  child: const NewServiceOrderPage(
    customerId: 10,
    customerDeviceId: 504,
    startAtOrderStep: true,
  ),
);

Widget _buildNewOrderRevision() => wrapWithProviders(
  serviceOrderRepository: _newOrderRepo(),
  customerDeviceRepository: _newOrderDeviceRepo(),
  customerRepository: _newOrderCustomerRepo(),
  child: const NewServiceOrderPage(
    customerId: 10,
    customerDeviceId: 504,
    originOrderId: 842,
    startAtOrderStep: true,
  ),
);

Widget _buildQrScanner() => wrapWithProviders(
  child: const QrScannerPage(
    cameraFactory: _VisualQrCamera.new,
    permissionGate: _VisualCameraPermissionGate(),
  ),
);

class _VisualQrCamera implements QrCamera {
  final ValueNotifier<bool> _torchOn = ValueNotifier(false);

  @override
  ValueListenable<bool> get torchOn => _torchOn;

  @override
  Widget buildPreview({required ValueChanged<String> onCode}) =>
      const ColoredBox(color: Colors.black);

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
  const _VisualCameraPermissionGate();

  @override
  Future<CameraPermissionStatus> check() async =>
      CameraPermissionStatus.granted;

  @override
  Future<CameraPermissionStatus> request() async =>
      CameraPermissionStatus.granted;

  @override
  Future<bool> openSettings() async => true;
}
