import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/pages/home/home_dashboard_controller.dart';

import '../../support/fakes/fake_service_order_repositories.dart';
import '../../support/fixtures/service_order_fixture.dart';

void main() {
  group('HomeDashboardController', () {
    test('loads statistics, recent orders, and duplicate count', () async {
      final orderRepo = FakeServiceOrderRepository();
      orderRepo.onGetStatistics = () async => Ok(
        DeviceStatistics(
          novo: StatisticsCount(total: 3, lastMonth: 1),
          aguardando: StatisticsCount(total: 2, lastMonth: 0),
          emAndamento: StatisticsCount(total: 5, lastMonth: 2),
          pronto: StatisticsCount(total: 4, lastMonth: 1),
          entregue: StatisticsCount(total: 10, lastMonth: 5),
          descartado: StatisticsCount(total: 1, lastMonth: 0),
          revisao: StatisticsCount(total: 1, lastMonth: 1),
          urgente: StatisticsCount(total: 2, lastMonth: 1),
          lastViewedDevices: const [],
        ),
      );
      orderRepo.onList = (_) async =>
          Ok(buildPage([buildServiceOrderSummary()]));

      final deviceRepo = FakeCustomerDeviceRepository();
      deviceRepo.onFindDuplicateCandidates = (_, _) async =>
          Ok(buildPage([buildDuplicateCandidateGroup()], totalElements: 3));

      final controller = HomeDashboardController(
        serviceOrderRepository: orderRepo,
        customerDeviceRepository: deviceRepo,
      );
      addTearDown(controller.dispose);

      await controller.load();

      expect(controller.statistics?.revisao.total, 1);
      expect(controller.recentOrders.length, 1);
      expect(controller.duplicateGroupsCount, 3);
      expect(controller.isLoading, isFalse);
    });
  });
}
