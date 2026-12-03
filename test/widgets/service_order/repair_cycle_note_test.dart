import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/widgets/service_order/repair_cycle_note.dart';

import '../../support/widget_test_harness.dart';

void main() {
  testWidgets('mostra o ciclo médio geral com uma casa decimal', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      const Scaffold(
        body: RepairCycleNote.general(
          semanticsIdentifier: 'newOrder.repairCycle.general',
          averageRepairDays: 4.25,
        ),
      ),
    );

    expect(
      find.text('Ciclo médio de reparo: 4,3 dias (últimos 90 dias)'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('newOrder.repairCycle.general'),
      findsOneWidget,
    );
  });

  testWidgets('indica quando o ciclo geral ainda não tem amostra', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      const Scaffold(
        body: RepairCycleNote.general(
          semanticsIdentifier: 'newOrder.repairCycle.general',
          averageRepairDays: null,
        ),
      ),
    );

    expect(
      find.text('Sem amostra de ciclo médio de reparo nos últimos 90 dias'),
      findsOneWidget,
    );
  });

  testWidgets('mostra o ciclo do tipo do aparelho com a amostra', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      Scaffold(
        body: RepairCycleNote.deviceType(
          semanticsIdentifier: 'orderDetails.repairCycle.deviceType',
          deviceTypeName: 'Televisor',
          average: const AverageRepairDaysByDeviceType(
            deviceTypeId: 7,
            deviceTypeName: 'Televisor',
            averageDays: 3.5,
            sampleCount: 12,
          ),
        ),
      ),
    );

    expect(
      find.text('Ciclo médio para Televisor: 3,5 dias · 12 OS'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('orderDetails.repairCycle.deviceType'),
      findsOneWidget,
    );
  });

  testWidgets('indica quando o tipo ainda não tem amostra', (tester) async {
    await pumpAppWidget(
      tester,
      Scaffold(
        body: RepairCycleNote.deviceType(
          semanticsIdentifier: 'orderDetails.repairCycle.deviceType',
          deviceTypeName: 'Televisor',
          average: null,
        ),
      ),
    );

    expect(
      find.text('Sem amostra de ciclo médio para Televisor'),
      findsOneWidget,
    );
  });
}
