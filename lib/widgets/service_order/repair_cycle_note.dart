import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:intl/intl.dart';

/// Indicação discreta do ciclo médio de reparo (WORKS-12).
///
/// Usada na Nova OS (geral e do tipo selecionado) e no Detalhe da OS (tipo do
/// aparelho). Quando não há amostra suficiente, informa isso em vez de esconder
/// o indicador — o operador sabe que a média ainda não existe.
class RepairCycleNote extends StatelessWidget {
  const RepairCycleNote({
    super.key,
    required this.semanticsIdentifier,
    required this.averageDays,
    this.sampleCount,
    this.deviceTypeName,
  });

  /// Ciclo médio geral da oficina (`averageRepairDays`).
  const RepairCycleNote.general({
    super.key,
    required this.semanticsIdentifier,
    required double? averageRepairDays,
  }) : averageDays = averageRepairDays,
       sampleCount = null,
       deviceTypeName = null;

  /// Ciclo médio do tipo [deviceTypeName]; `null` = sem amostra para o tipo.
  RepairCycleNote.deviceType({
    super.key,
    required this.semanticsIdentifier,
    required String this.deviceTypeName,
    required AverageRepairDaysByDeviceType? average,
  }) : averageDays = average?.averageDays,
       sampleCount = average?.sampleCount;

  final String semanticsIdentifier;
  final double? averageDays;
  final int? sampleCount;
  final String? deviceTypeName;

  static final NumberFormat _decimal = NumberFormat('#,##0.0', 'pt_BR');

  String get _text {
    final days = averageDays;
    final type = deviceTypeName?.trim();
    final isGeneral = type == null || type.isEmpty;
    if (days == null) {
      return isGeneral
          ? 'Sem amostra de ciclo médio de reparo nos últimos 90 dias'
          : 'Sem amostra de ciclo médio para $type';
    }
    final formatted = '${_decimal.format(days)} dia${days == 1 ? '' : 's'}';
    if (isGeneral) {
      return 'Ciclo médio de reparo: $formatted (últimos 90 dias)';
    }
    final sample = sampleCount;
    final sampleLabel = sample == null || sample <= 0 ? '' : ' · $sample OS';
    return 'Ciclo médio para $type: $formatted$sampleLabel';
  }

  @override
  Widget build(BuildContext context) {
    final text = _text;
    return Semantics(
      identifier: semanticsIdentifier,
      container: true,
      label: text,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: WsColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          border: Border.all(color: WsColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 6,
          children: [
            const Icon(
              Icons.timelapse_outlined,
              size: 15,
              color: WsColors.textSecondary,
            ),
            Flexible(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: WsColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
