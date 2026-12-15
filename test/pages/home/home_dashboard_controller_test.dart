import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/home/home_dashboard_controller.dart';

import '../../support/fakes/fake_service_order_repositories.dart';
import '../../support/fixtures/service_order_fixture.dart';
import '../../support/ui_message_recorder.dart';

void main() {
  group('HomeDashboardController', () {
    test('loads statistics, recent orders, and duplicate count', () async {
      final orderRepo = FakeServiceOrderRepository();
      orderRepo.onGetStatistics = () async => Ok(
        _statistics(
          novo: 3,
          emAndamento: 5,
          aguardando: 2,
          aprovado: 4,
          naoAprovado: 1,
          pronto: 4,
          entregueTotal: 10,
          entregueLastMonth: 5,
          descartadoTotal: 1,
          descartadoLastMonth: 0,
          revisao: 1,
          urgente: 2,
        ),
      );
      orderRepo.onList = (query) async {
        if (_isAttentionOverlapQuery(query)) {
          return Ok(buildPage(const [], size: 1, totalElements: 1, last: true));
        }
        return Ok(buildPage([buildServiceOrderSummary()]));
      };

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

    test('Em aberto soma os seis status abertos, incluindo aprovado', () async {
      final orderRepo = FakeServiceOrderRepository();
      orderRepo.onGetStatistics = () async => Ok(
        _statistics(
          novo: 2,
          emAndamento: 3,
          aguardando: 4,
          aprovado: 5,
          naoAprovado: 1,
          pronto: 2,
          // Encerradas não entram em "Em aberto".
          entregueTotal: 90,
          descartadoTotal: 80,
        ),
      );
      orderRepo.onList = (query) async {
        if (_isAttentionOverlapQuery(query)) {
          return Ok(buildPage(const [], size: 1, last: true));
        }
        return Ok(buildPage(const []));
      };

      final controller = HomeDashboardController(
        serviceOrderRepository: orderRepo,
        customerDeviceRepository: FakeCustomerDeviceRepository()
          ..onFindDuplicateCandidates = (_, _) async =>
              Ok(buildPage(const [], totalElements: 0)),
      );
      addTearDown(controller.dispose);

      await controller.load();

      expect(controller.openOrdersCount, 17);
      expect(controller.readyForDeliveryCount, 2);
    });

    test(
      'Precisam de atenção = URGENTE + REVISAO − interseção de OS abertas',
      () async {
        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onGetStatistics = () async =>
            Ok(_statistics(revisao: 4, urgente: 5));
        final queries = <ServiceOrderQuery>[];
        orderRepo.onList = (query) async {
          queries.add(query);
          if (_isAttentionOverlapQuery(query)) {
            return Ok(
              buildPage(const [], size: 1, totalElements: 2, last: true),
            );
          }
          return Ok(buildPage(const []));
        };

        final controller = HomeDashboardController(
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: FakeCustomerDeviceRepository()
            ..onFindDuplicateCandidates = (_, _) async =>
                Ok(buildPage(const [], totalElements: 0)),
        );
        addTearDown(controller.dispose);

        await controller.load();

        final overlapQuery = queries.singleWhere(_isAttentionOverlapQuery);
        expect(overlapQuery.status, containsAll(StatusEnum.openValues));
        expect(overlapQuery.status, hasLength(StatusEnum.openValues.length));
        expect(overlapQuery.urgency, isTrue);
        expect(overlapQuery.revision, isTrue);
        expect(overlapQuery.size, 1);

        expect(controller.attentionOverlapCount, 2);
        expect(controller.attentionCount, 7); // 5 + 4 - 2
      },
    );

    test('interseção falhando zera X e não publica erro extra', () async {
      final orderRepo = FakeServiceOrderRepository();
      orderRepo.onGetStatistics = () async =>
          Ok(_statistics(revisao: 4, urgente: 5));
      orderRepo.onList = (query) async {
        if (_isAttentionOverlapQuery(query)) {
          return const Err(NetworkFailure());
        }
        return Ok(buildPage([buildServiceOrderSummary()]));
      };

      final controller = HomeDashboardController(
        serviceOrderRepository: orderRepo,
        customerDeviceRepository: FakeCustomerDeviceRepository()
          ..onFindDuplicateCandidates = (_, _) async =>
              Ok(buildPage(const [], totalElements: 0)),
      );
      addTearDown(controller.dispose);
      final messages = recordMessages(controller);

      await controller.load();

      expect(controller.attentionOverlapCount, 0);
      expect(controller.attentionCount, 9); // 5 + 4
      expect(messages, isEmpty);
    });

    test(
      'Encerradas em 30 dias = entregue.lastMonth + descartado.lastMonth',
      () async {
        final orderRepo = FakeServiceOrderRepository();
        orderRepo.onGetStatistics = () async => Ok(
          _statistics(
            entregueTotal: 100,
            entregueLastMonth: 7,
            descartadoTotal: 20,
            descartadoLastMonth: 3,
          ),
        );
        orderRepo.onList = (query) async {
          if (_isAttentionOverlapQuery(query)) {
            return Ok(buildPage(const [], size: 1, last: true));
          }
          return Ok(buildPage(const []));
        };

        final controller = HomeDashboardController(
          serviceOrderRepository: orderRepo,
          customerDeviceRepository: FakeCustomerDeviceRepository()
            ..onFindDuplicateCandidates = (_, _) async =>
                Ok(buildPage(const [], totalElements: 0)),
        );
        addTearDown(controller.dispose);

        await controller.load();

        expect(controller.closedInLast30DaysCount, 10);
      },
    );
  });
}

bool _isAttentionOverlapQuery(ServiceOrderQuery query) =>
    query.urgency == true && query.revision == true;

DeviceStatistics _statistics({
  int novo = 0,
  int emAndamento = 0,
  int aguardando = 0,
  int aprovado = 0,
  int naoAprovado = 0,
  int pronto = 0,
  int entregueTotal = 0,
  int entregueLastMonth = 0,
  int descartadoTotal = 0,
  int descartadoLastMonth = 0,
  int revisao = 0,
  int urgente = 0,
}) {
  StatisticsCount count(int total, [int lastMonth = 0]) =>
      StatisticsCount(total: total, lastMonth: lastMonth);
  return DeviceStatistics(
    novo: count(novo),
    aguardando: count(aguardando),
    emAndamento: count(emAndamento),
    aprovado: count(aprovado),
    naoAprovado: count(naoAprovado),
    pronto: count(pronto),
    entregue: count(entregueTotal, entregueLastMonth),
    descartado: count(descartadoTotal, descartadoLastMonth),
    revisao: count(revisao),
    urgente: count(urgente),
    lastViewedDevices: const [],
  );
}
