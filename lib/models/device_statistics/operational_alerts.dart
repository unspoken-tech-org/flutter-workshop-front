import 'package:flutter_workshop_front/core/format/catalog_name_key.dart';

/// Alertas operacionais e ciclo médio de reparo entregues pela API em
/// `GET /v1/service-orders/statistics` (`operationalAlerts`).
///
/// O objeto é aditivo: respostas antigas (sem `operationalAlerts`) continuam
/// válidas e são lidas como `null` em [DeviceStatistics.operationalAlerts].
class OperationalAlerts {
  const OperationalAlerts({
    this.readyAwaitingPickupCount = 0,
    this.withoutContactCount = 0,
    this.withoutContactWaitingCount = 0,
    this.withoutContactNotApprovedCount = 0,
    this.averageRepairDays,
    this.averageRepairDaysByDeviceType = const [],
    this.thresholds = const AlertThresholds(),
  });

  /// OS `PRONTO` sem data de saída há mais de [AlertThresholds.readyDays].
  final int readyAwaitingPickupCount;

  /// OS em `AGUARDANDO`/`NAO_APROVADO` sem contato há mais de
  /// [AlertThresholds.noContactDays].
  final int withoutContactCount;
  final int withoutContactWaitingCount;
  final int withoutContactNotApprovedCount;

  /// Média de dias entre a entrada e o primeiro `PRONTO` nos últimos 90 dias,
  /// descontando o tempo em `AGUARDANDO`. `null` quando não há amostra.
  final double? averageRepairDays;

  /// Ciclo médio por tipo de aparelho, de `averageRepairDaysByDeviceType`.
  final List<AverageRepairDaysByDeviceType> averageRepairDaysByDeviceType;

  final AlertThresholds thresholds;

  int get readyDays => thresholds.readyDays;
  int get noContactDays => thresholds.noContactDays;

  /// Entrada de ciclo médio do tipo [deviceTypeName], ou `null` sem amostra.
  ///
  /// A API expõe o tipo pelo nome (as OS não trazem `deviceTypeId`), então a
  /// comparação usa a mesma chave do catálogo — sem acento, maiúsculas ou
  /// pontuação.
  AverageRepairDaysByDeviceType? forDeviceType(String deviceTypeName) {
    final key = CatalogNameKey.of(deviceTypeName);
    if (key.isEmpty) return null;
    for (final item in averageRepairDaysByDeviceType) {
      if (CatalogNameKey.of(item.deviceTypeName) == key) return item;
    }
    return null;
  }

  factory OperationalAlerts.fromJson(Map<String, dynamic> json) {
    final rawThresholds = json['thresholds'];
    return OperationalAlerts(
      readyAwaitingPickupCount:
          (json['readyAwaitingPickupCount'] as num?)?.toInt() ?? 0,
      withoutContactCount: (json['withoutContactCount'] as num?)?.toInt() ?? 0,
      withoutContactWaitingCount:
          (json['withoutContactWaitingCount'] as num?)?.toInt() ?? 0,
      withoutContactNotApprovedCount:
          (json['withoutContactNotApprovedCount'] as num?)?.toInt() ?? 0,
      averageRepairDays: (json['averageRepairDays'] as num?)?.toDouble(),
      averageRepairDaysByDeviceType:
          (json['averageRepairDaysByDeviceType'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(AverageRepairDaysByDeviceType.fromJson)
              .toList(),
      thresholds: rawThresholds is Map<String, dynamic>
          ? AlertThresholds.fromJson(rawThresholds)
          : const AlertThresholds(),
    );
  }
}

/// Ciclo médio de reparo de um tipo de aparelho.
class AverageRepairDaysByDeviceType {
  const AverageRepairDaysByDeviceType({
    required this.deviceTypeId,
    required this.deviceTypeName,
    required this.averageDays,
    required this.sampleCount,
  });

  final int deviceTypeId;
  final String deviceTypeName;
  final double averageDays;

  /// Quantidade de OS usadas na média.
  final int sampleCount;

  factory AverageRepairDaysByDeviceType.fromJson(Map<String, dynamic> json) {
    return AverageRepairDaysByDeviceType(
      deviceTypeId: (json['deviceTypeId'] as num?)?.toInt() ?? 0,
      deviceTypeName: json['deviceTypeName'] as String? ?? '',
      averageDays: (json['averageDays'] as num?)?.toDouble() ?? 0,
      sampleCount: (json['sampleCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Limiares (em dias) que a API aplica aos alertas e ao filtro `alert=`.
class AlertThresholds {
  const AlertThresholds({
    this.readyDays = 7,
    this.noContactDays = 5,
    this.discardNoticeDays = 180,
  });

  final int readyDays;
  final int noContactDays;
  final int discardNoticeDays;

  factory AlertThresholds.fromJson(Map<String, dynamic> json) {
    return AlertThresholds(
      readyDays: (json['readyDays'] as num?)?.toInt() ?? 7,
      noContactDays: (json['noContactDays'] as num?)?.toInt() ?? 5,
      discardNoticeDays: (json['discardNoticeDays'] as num?)?.toInt() ?? 180,
    );
  }
}
