import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';

void main() {
  group('DeviceStatistics.operationalAlerts', () {
    test('lê respostas antigas sem o objeto como null (retrocompatível)', () {
      final statistics = DeviceStatistics.fromJson(_statisticsJson());

      expect(statistics.operationalAlerts, isNull);
      expect(statistics.pronto.total, 3);
    });

    test('lê o objeto opcional com contagens, ciclo médio e limiares', () {
      final statistics = DeviceStatistics.fromJson(
        _statisticsJson(
          operationalAlerts: {
            'readyAwaitingPickupCount': 4,
            'withoutContactCount': 5,
            'withoutContactWaitingCount': 2,
            'withoutContactNotApprovedCount': 3,
            'averageRepairDays': 4.25,
            'averageRepairDaysByDeviceType': [
              {
                'deviceTypeId': 7,
                'deviceTypeName': 'Televisor',
                'averageDays': 3.5,
                'sampleCount': 12,
              },
            ],
            'thresholds': {
              'readyDays': 10,
              'noContactDays': 3,
              'discardNoticeDays': 90,
            },
          },
        ),
      );

      final alerts = statistics.operationalAlerts;
      expect(alerts, isNotNull);
      expect(alerts!.readyAwaitingPickupCount, 4);
      expect(alerts.withoutContactCount, 5);
      expect(alerts.withoutContactWaitingCount, 2);
      expect(alerts.withoutContactNotApprovedCount, 3);
      expect(alerts.averageRepairDays, 4.25);
      expect(alerts.readyDays, 10);
      expect(alerts.noContactDays, 3);
      expect(alerts.thresholds.discardNoticeDays, 90);
      expect(alerts.averageRepairDaysByDeviceType, hasLength(1));
      expect(
        alerts.averageRepairDaysByDeviceType.single.deviceTypeName,
        'Televisor',
      );
      expect(alerts.averageRepairDaysByDeviceType.single.sampleCount, 12);
    });
  });

  group('OperationalAlerts', () {
    test(
      'assume os defaults 7/5/180 quando thresholds não vem na resposta',
      () {
        final alerts = OperationalAlerts.fromJson({
          'readyAwaitingPickupCount': 1,
          'withoutContactCount': 0,
        });

        expect(alerts.readyDays, 7);
        expect(alerts.noContactDays, 5);
        expect(alerts.thresholds.discardNoticeDays, 180);
        expect(alerts.averageRepairDays, isNull);
        expect(alerts.averageRepairDaysByDeviceType, isEmpty);
      },
    );

    test('mantém averageRepairDays nulo quando não há amostra', () {
      final alerts = OperationalAlerts.fromJson({'averageRepairDays': null});

      expect(alerts.averageRepairDays, isNull);
    });

    test('forDeviceType compara sem acento, caixa ou pontuação', () {
      const alerts = OperationalAlerts(
        averageRepairDaysByDeviceType: [
          AverageRepairDaysByDeviceType(
            deviceTypeId: 7,
            deviceTypeName: 'Micro-ondas',
            averageDays: 2.5,
            sampleCount: 4,
          ),
        ],
      );

      expect(alerts.forDeviceType('microondas')?.averageDays, 2.5);
      expect(alerts.forDeviceType('Micro-Óndas')?.sampleCount, 4);
      expect(alerts.forDeviceType('Televisor'), isNull);
      expect(alerts.forDeviceType('  '), isNull);
    });
  });
}

Map<String, dynamic> _statisticsJson({
  Map<String, dynamic>? operationalAlerts,
}) {
  Map<String, dynamic> count(int total) => {'total': total, 'lastMonth': 0};
  return {
    'NOVO': count(0),
    'AGUARDANDO': count(1),
    'EM_ANDAMENTO': count(2),
    'PRONTO': count(3),
    'ENTREGUE': count(4),
    'DESCARTADO': count(0),
    'REVISAO': count(0),
    'URGENTE': count(0),
    'last_viewed_devices': const <dynamic>[],
    if (operationalAlerts != null) 'operationalAlerts': operationalAlerts,
  };
}
