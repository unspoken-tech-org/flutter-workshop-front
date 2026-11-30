import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/home/widgets/dashboard_stats_section.dart';

void main() {
  testWidgets('Em revisão abre a listagem só com OS abertas (R49)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    ServiceOrderQuery? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DashboardStatsSection(
              statistics: _statistics(),
              onStatTap: (query) => tapped = query,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.bySemanticsIdentifier('home.stat.revision'));
    await tester.pump();

    expect(tapped, isNotNull);
    expect(tapped!.revision, isTrue);
    expect(tapped!.size, 12);
    expect(tapped!.status, containsAll(StatusEnum.openValues));
    expect(tapped!.status, hasLength(StatusEnum.openValues.length));
    expect(tapped!.status, isNot(contains(StatusEnum.delivered)));
    expect(tapped!.status, isNot(contains(StatusEnum.disposed)));
  });
}

DeviceStatistics _statistics() {
  StatisticsCount zero() => StatisticsCount(total: 0, lastMonth: 0);
  return DeviceStatistics(
    novo: zero(),
    aguardando: zero(),
    emAndamento: zero(),
    pronto: zero(),
    entregue: zero(),
    descartado: zero(),
    revisao: StatisticsCount(total: 2, lastMonth: 0),
    urgente: zero(),
    lastViewedDevices: const [],
  );
}
