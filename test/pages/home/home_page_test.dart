import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:provider/provider.dart';

import '../../support/fakes/fake_service_order_repositories.dart';
import '../../support/fixtures/service_order_fixture.dart';

void main() {
  testWidgets(
    'HomePage renders header, duplicate banner, stats, and recent orders',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1080);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final orderRepo = FakeServiceOrderRepository();
      orderRepo.onGetStatistics = () async => Ok(
        DeviceStatistics(
          novo: StatisticsCount(total: 2, lastMonth: 1),
          aguardando: StatisticsCount(total: 1, lastMonth: 0),
          emAndamento: StatisticsCount(total: 4, lastMonth: 2),
          pronto: StatisticsCount(total: 3, lastMonth: 1),
          entregue: StatisticsCount(total: 10, lastMonth: 4),
          descartado: StatisticsCount(total: 1, lastMonth: 0),
          revisao: StatisticsCount(total: 2, lastMonth: 1),
          urgente: StatisticsCount(total: 1, lastMonth: 1),
          lastViewedDevices: const [],
        ),
      );
      orderRepo.onList = (_) async => Ok(
        buildPage([buildServiceOrderSummary(id: 1001, problem: 'Sem som')]),
      );

      final deviceRepo = FakeCustomerDeviceRepository();
      deviceRepo.onFindDuplicateCandidates = (_, _) async =>
          Ok(buildPage([buildDuplicateCandidateGroup()], totalElements: 2));

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ServiceOrderRepository>.value(value: orderRepo),
            Provider<CustomerDeviceRepository>.value(value: deviceRepo),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Início'), findsWidgets);
      expect(
        find.textContaining('possíveis aparelhos duplicados'),
        findsOneWidget,
      );
      expect(find.text('Em revisão'), findsOneWidget);
      expect(find.text('Sem som'), findsOneWidget);
    },
  );

  testWidgets('HomePage expõe home.stats.retry quando as estatísticas falham', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final orderRepo = FakeServiceOrderRepository();
    orderRepo.onGetStatistics = () async => const Err(NetworkFailure());
    orderRepo.onList = (_) async => Ok(buildPage([]));

    final deviceRepo = FakeCustomerDeviceRepository()
      ..onFindDuplicateCandidates = (_, _) async =>
          Ok(buildPage([], totalElements: 0));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ServiceOrderRepository>.value(value: orderRepo),
          Provider<CustomerDeviceRepository>.value(value: deviceRepo),
          ChangeNotifierProvider(create: (_) => WsDrawerController()),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsIdentifier('home.stats.retry'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
  });
}
