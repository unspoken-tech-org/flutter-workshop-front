import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/home_table/device_data_table.dart';

DeviceStatistics makeDeviceStatistics({
  StatisticsCount? novo,
  StatisticsCount? aguardando,
  StatisticsCount? emAndamento,
  StatisticsCount? pronto,
  StatisticsCount? entregue,
  StatisticsCount? descartado,
  StatisticsCount? revisao,
  StatisticsCount? urgente,
  List<DeviceDataTable> lastViewedDevices = const [],
  OperationalAlerts? operationalAlerts,
}) {
  StatisticsCount zero() => StatisticsCount(total: 0, lastMonth: 0);
  return DeviceStatistics(
    novo: novo ?? zero(),
    aguardando: aguardando ?? zero(),
    emAndamento: emAndamento ?? zero(),
    pronto: pronto ?? zero(),
    entregue: entregue ?? zero(),
    descartado: descartado ?? zero(),
    revisao: revisao ?? zero(),
    urgente: urgente ?? zero(),
    lastViewedDevices: lastViewedDevices,
    operationalAlerts: operationalAlerts,
  );
}
