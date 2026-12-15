import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/device_data_table.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';

class DeviceStatistics {
  final StatisticsCount novo;
  final StatisticsCount aguardando;
  final StatisticsCount emAndamento;
  final StatisticsCount aprovado;
  final StatisticsCount naoAprovado;
  final StatisticsCount pronto;
  final StatisticsCount entregue;
  final StatisticsCount descartado;
  final StatisticsCount revisao;
  final StatisticsCount urgente;
  final List<DeviceDataTable> lastViewedDevices;

  /// Alertas operacionais e ciclo médio de reparo (WORKS-11). `null` quando a
  /// API ainda não expõe o objeto — leitura retrocompatível.
  final OperationalAlerts? operationalAlerts;

  DeviceStatistics({
    required this.novo,
    required this.aguardando,
    required this.emAndamento,
    StatisticsCount? aprovado,
    StatisticsCount? naoAprovado,
    required this.pronto,
    required this.entregue,
    required this.descartado,
    required this.revisao,
    required this.urgente,
    required this.lastViewedDevices,
    this.operationalAlerts,
  }) : aprovado = aprovado ?? StatisticsCount(total: 0, lastMonth: 0),
       naoAprovado = naoAprovado ?? StatisticsCount(total: 0, lastMonth: 0);

  factory DeviceStatistics.fromJson(Map<String, dynamic> json) {
    StatisticsCount optionalCount(String key) {
      final raw = json[key];
      if (raw is Map<String, dynamic>) return StatisticsCount.fromJson(raw);
      return StatisticsCount(total: 0, lastMonth: 0);
    }

    return DeviceStatistics(
      novo: StatisticsCount.fromJson(
        json[StatusEnum.newDevice.dbName] as Map<String, dynamic>,
      ),
      aguardando: StatisticsCount.fromJson(
        json[StatusEnum.waitingApproval.dbName] as Map<String, dynamic>,
      ),
      emAndamento: StatisticsCount.fromJson(
        json[StatusEnum.inProgress.dbName] as Map<String, dynamic>,
      ),
      aprovado: optionalCount('APROVADO'),
      naoAprovado: optionalCount('NAO_APROVADO'),
      pronto: StatisticsCount.fromJson(
        json[StatusEnum.ready.dbName] as Map<String, dynamic>,
      ),
      entregue: StatisticsCount.fromJson(
        json[StatusEnum.delivered.dbName] as Map<String, dynamic>,
      ),
      descartado: StatisticsCount.fromJson(
        json[StatusEnum.disposed.dbName] as Map<String, dynamic>,
      ),
      revisao: StatisticsCount.fromJson(
        json['REVISAO'] as Map<String, dynamic>,
      ),
      urgente: StatisticsCount.fromJson(
        json['URGENTE'] as Map<String, dynamic>,
      ),
      lastViewedDevices: (json['last_viewed_devices'] as List<dynamic>)
          .map((e) => DeviceDataTable.fromJson(e as Map<String, dynamic>))
          .toList(),
      operationalAlerts: switch (json['operationalAlerts']) {
        final Map<String, dynamic> alerts => OperationalAlerts.fromJson(alerts),
        _ => null,
      },
    );
  }
}

class StatisticsCount {
  final int total;
  final int lastMonth;

  StatisticsCount({required this.total, required this.lastMonth});

  factory StatisticsCount.fromJson(Map<String, dynamic> json) {
    return StatisticsCount(
      total: json['total'] as int,
      lastMonth: json['lastMonth'] as int,
    );
  }
}
