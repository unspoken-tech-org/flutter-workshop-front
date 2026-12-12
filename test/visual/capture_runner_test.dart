@Tags(['visual'])
library;

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/accessory_item.dart';
import 'package:flutter_workshop_front/models/service_order/service_order.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_page.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:provider/provider.dart';

import '../support/baseline_capture.dart';
import '../support/fakes/fake_catalog_repository.dart';
import '../support/fakes/fake_service_order_repositories.dart';
import '../support/fakes/fake_whatsapp_session_repository.dart';
import '../support/fixtures/device_statistics_fixture.dart';
import '../support/fixtures/service_order_fixture.dart';

const _flutterRoot = String.fromEnvironment('FLUTTER_ROOT');
const _outDir = String.fromEnvironment('CAPTURE_OUT');
const _scenarioFilter = String.fromEnvironment('CAPTURE_SCENARIO');
const _viewportsRaw = String.fromEnvironment(
  'CAPTURE_VIEWPORTS',
  defaultValue: 'desktop,mobile',
);

const Map<String, Size> _viewportPresets = {
  'desktop': Size(1280, 900),
  'mobile': Size(390, 844),
  '360': Size(360, 800),
};

typedef _ScenarioBuilder = Widget Function();

Map<String, _ScenarioBuilder> _buildScenarios() => {
  'os_details': _buildOsDetails,
  'os_list': _buildOsList,
};

Widget _buildOsDetails() {
  final orderRepo = FakeServiceOrderRepository();
  orderRepo.onSearchAccessories = (_, _) async =>
      const Ok(AccessoriesResult(results: [], suggestions: []));
  orderRepo.onGetStatistics = () async => Ok(makeDeviceStatistics());
  orderRepo.onGetById = (_) async => Ok(
    buildServiceOrder(
      id: 1001,
      status: StatusEnum.ready,
      warrantyDays: 90,
      warrantyUntil: DateTime(2026, 10, 1),
      inWarranty: true,
      accessories: const [
        ServiceOrderAccessory(id: 1, name: 'Cabo de força'),
        ServiceOrderAccessory(id: 2, name: 'Controle remoto'),
      ],
    ),
  );

  return MultiProvider(
    providers: [
      Provider<ServiceOrderRepository>.value(value: orderRepo),
      Provider<WhatsAppSessionRepository>.value(
        value: FakeWhatsAppSessionRepository(),
      ),
      Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
      Provider<CustomerDeviceRepository>.value(
        value: FakeCustomerDeviceRepository(),
      ),
      ChangeNotifierProvider(create: (_) => WsDrawerController()),
    ],
    child: const ServiceOrderDetailsPage(orderId: 1001),
  );
}

Widget _buildOsList() {
  final items = [
    buildServiceOrderSummary(
      id: 1001,
      customerName: 'Maria Silva',
      status: StatusEnum.inProgress,
    ),
    buildServiceOrderSummary(
      id: 1002,
      customerName: 'João Pereira',
      status: StatusEnum.ready,
    ),
    buildServiceOrderSummary(
      id: 1003,
      customerName: 'Ana Costa',
      status: StatusEnum.waitingApproval,
    ),
    buildServiceOrderSummary(
      id: 1004,
      customerName: 'Carlos Souza',
      status: StatusEnum.delivered,
    ),
  ];

  final orderRepo = FakeServiceOrderRepository()
    ..onList = (_) async =>
        Ok(buildPage(items, size: 12, totalElements: items.length, last: true));

  return MultiProvider(
    providers: [
      Provider<ServiceOrderRepository>.value(value: orderRepo),
      Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
      ChangeNotifierProvider(create: (_) => WsDrawerController()),
    ],
    child: const ServiceOrdersListPage(),
  );
}

List<String> _parseViewports() {
  return _viewportsRaw
      .split(',')
      .map((v) => v.trim())
      .where((v) => v.isNotEmpty)
      .toList();
}

void main() {
  final scenarios = _buildScenarios();
  final requestedViewports = _parseViewports();

  group(
    'visual capture harness',
    () {
      setUpAll(() async {
        await loadRealFlutterFonts(_flutterRoot);
      });

      for (final entry in scenarios.entries) {
        final scenarioName = entry.key;
        if (_scenarioFilter.isNotEmpty && _scenarioFilter != scenarioName) {
          continue;
        }

        for (final vpName in requestedViewports) {
          final size = _viewportPresets[vpName];
          if (size == null) {
            throw ArgumentError(
              'Viewport desconhecido: "$vpName". '
              'Disponíveis: ${_viewportPresets.keys.join(', ')}',
            );
          }

          testWidgets('$scenarioName [$vpName]', (tester) async {
            configureBaselineViewport(tester, size: size);
            final boundaryKey = GlobalKey();

            await tester.pumpWidget(
              RepaintBoundary(
                key: boundaryKey,
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: withTestRoboto(
                    WsTheme.light(disablePageTransitions: true),
                  ),
                  home: entry.value(),
                ),
              ),
            );

            // Usa pumps curtos para não travar caso haja animação contínua.
            for (var i = 0; i < 10; i++) {
              await tester.pump(const Duration(milliseconds: 50));
            }

            final outPath = '$_outDir/${scenarioName}_$vpName.png';
            await captureBaselinePng(tester, boundaryKey, outPath);
          });
        }
      }
    },
    skip: _outDir.isEmpty
        ? 'Execução sob demanda via scripts/capture-screen.sh'
        : false,
  );
}
