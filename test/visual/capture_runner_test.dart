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
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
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

class _VisualScenario {
  const _VisualScenario({
    required this.builder,
    this.afterPump,
    this.useSnackBarKey = false,
  });

  final Widget Function() builder;
  final Future<void> Function(WidgetTester tester)? afterPump;
  final bool useSnackBarKey;
}

Future<void> _pumpFrames(WidgetTester tester, {int count = 10}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

bool _matchesScenario(String scenarioName, String filter) {
  if (filter.isEmpty) return true;
  if (filter.endsWith('*')) {
    return scenarioName.startsWith(filter.substring(0, filter.length - 1));
  }
  return scenarioName == filter;
}

Map<String, _VisualScenario> _buildScenarios() => {
  'os_details': const _VisualScenario(builder: _buildOsDetails),
  'os_details__tab_historico': _VisualScenario(
    builder: _buildOsDetails,
    afterPump: (tester) async {
      final tab = find.text('Histórico do Aparelho');
      if (tab.evaluate().isNotEmpty) {
        await tester.ensureVisible(tab.first);
        await tester.tap(tab.first);
        await _pumpFrames(tester);
      }
    },
  ),
  'os_details__modal_pagamento': _VisualScenario(
    builder: _buildOsDetails,
    afterPump: (tester) async {
      final btn = find.text('Adicionar');
      if (btn.evaluate().isNotEmpty) {
        await tester.ensureVisible(btn.first);
        await tester.tap(btn.first);
        await _pumpFrames(tester);
      }
    },
  ),
  'os_details__modal_entrega': _VisualScenario(
    builder: _buildOsDetails,
    afterPump: (tester) async {
      final statusBtn = find.text('Pronto');
      if (statusBtn.evaluate().isNotEmpty) {
        await tester.tap(statusBtn.first);
        await _pumpFrames(tester);
        final delivered = find.text('Entregue');
        if (delivered.evaluate().isNotEmpty) {
          await tester.tap(delivered.first);
          await _pumpFrames(tester);
        }
      }
    },
  ),
  'os_details__snackbar_sucesso': _VisualScenario(
    builder: _buildOsDetails,
    useSnackBarKey: true,
    afterPump: (tester) async {
      SnackBarUtil().showSuccess('Ordem de serviço atualizada com sucesso.');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
    },
  ),
  'os_list': const _VisualScenario(builder: _buildOsList),
  'os_list__empty': const _VisualScenario(builder: _buildOsListEmpty),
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

Widget _buildOsListEmpty() {
  final orderRepo = FakeServiceOrderRepository()
    ..onList = (_) async =>
        Ok(buildPage(const [], size: 12, totalElements: 0, last: true));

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
        if (!_matchesScenario(scenarioName, _scenarioFilter)) {
          continue;
        }
        final scenario = entry.value;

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
                  navigatorKey: scenario.useSnackBarKey
                      ? SnackBarUtil().navigatorKey
                      : null,
                  scaffoldMessengerKey: scenario.useSnackBarKey
                      ? SnackBarUtil().scaffoldKey
                      : null,
                  theme: withTestRoboto(
                    WsTheme.light(disablePageTransitions: true),
                  ),
                  home: scenario.builder(),
                ),
              ),
            );

            await _pumpFrames(tester);
            if (scenario.afterPump != null) {
              await scenario.afterPump!(tester);
            }

            final outPath = '$_outDir/${scenarioName}_$vpName.png';
            await captureBaselinePng(tester, boundaryKey, outPath);

            // Drena timers de auto-dismiss (ex.: SnackBarUtil) antes do teardown.
            if (scenario.useSnackBarKey) {
              await tester.pump(const Duration(seconds: 4));
            }
          });
        }
      }
    },
    skip: _outDir.isEmpty
        ? 'Execução sob demanda via scripts/capture-screen.sh'
        : false,
  );
}
