import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/home/widgets/dashboard_stats_section.dart';

import '../../support/widget_test_harness.dart';

void main() {
  group('DashboardStatsSection', () {
    testWidgets('mostra os quatro indicadores com detalhes do Stitch', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: DashboardStatsSection(
              statistics: _statistics(),
              attentionCount: 1,
              onStatTap: (_) {},
            ),
          ),
        ),
        surfaceSize: const Size(1440, 1080),
      );

      expect(find.text('Em aberto'), findsOneWidget);
      expect(find.text('Precisam de atenção'), findsOneWidget);
      expect(find.text('Prontos para entrega'), findsOneWidget);
      expect(find.text('Encerradas em 30 dias'), findsOneWidget);
      expect(find.text('Encerradas este mês'), findsNothing);

      // Em aberto = soma dos seis status abertos (1 cada).
      expect(find.text('6'), findsOneWidget);
      expect(find.text('1 nova'), findsOneWidget);
      expect(find.text('1 em andamento'), findsOneWidget);

      // Precisam de atenção vem do controller (U + R - X).
      expect(find.text('1 em revisão'), findsOneWidget);
      expect(find.text('1 urgente'), findsOneWidget);

      expect(find.text('1 pronto'), findsOneWidget);
      expect(find.text('1 entregue'), findsOneWidget);
      expect(find.text('1 descartada'), findsOneWidget);
      expect(find.bySemanticsIdentifier('home.stat.open'), findsOneWidget);
      expect(find.bySemanticsIdentifier('home.stat.attention'), findsOneWidget);
      expect(find.bySemanticsIdentifier('home.stat.ready'), findsOneWidget);
      expect(find.bySemanticsIdentifier('home.stat.closed'), findsOneWidget);
    });

    testWidgets('Em aberto abre a listagem com os seis status abertos', (
      tester,
    ) async {
      ServiceOrderQuery? tapped;
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: DashboardStatsSection(
              statistics: _statistics(),
              attentionCount: 1,
              onStatTap: (query) => tapped = query,
            ),
          ),
        ),
        surfaceSize: const Size(1440, 1080),
      );

      await tester.tap(find.bySemanticsIdentifier('home.stat.open'));
      await tester.pump();

      expect(tapped, isNotNull);
      expect(tapped!.status, containsAll(StatusEnum.openValues));
      expect(tapped!.status, hasLength(StatusEnum.openValues.length));
      expect(tapped!.status, isNot(contains(StatusEnum.delivered)));
      expect(tapped!.status, isNot(contains(StatusEnum.disposed)));
      expect(tapped!.urgency, isNull);
      expect(tapped!.revision, isNull);
    });

    testWidgets('Em revisão abre a listagem só com OS abertas (R49)', (
      tester,
    ) async {
      ServiceOrderQuery? tapped;
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: DashboardStatsSection(
              statistics: _statistics(),
              attentionCount: 1,
              onStatTap: (query) => tapped = query,
            ),
          ),
        ),
        surfaceSize: const Size(1440, 1080),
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

    testWidgets('cada parte de Precisam de atenção tem sua própria navegação', (
      tester,
    ) async {
      ServiceOrderQuery? tapped;
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: DashboardStatsSection(
              statistics: _statistics(),
              attentionCount: 1,
              onStatTap: (query) => tapped = query,
            ),
          ),
        ),
        surfaceSize: const Size(1440, 1080),
      );

      await tester.tap(find.bySemanticsIdentifier('home.stat.revision'));
      await tester.pump();
      expect(tapped?.revision, isTrue);
      expect(tapped?.urgency, isNull);
      expect(tapped?.status, containsAll(StatusEnum.openValues));

      tapped = null;
      await tester.tap(find.bySemanticsIdentifier('home.stat.urgent'));
      await tester.pump();
      expect(tapped?.urgency, isTrue);
      expect(tapped?.revision, isNull);
      expect(tapped?.status, containsAll(StatusEnum.openValues));

      // O card inteiro abre a listagem com o filtro de atenção.
      tapped = null;
      await tester.tap(find.text('Precisam de atenção'));
      await tester.pump();
      expect(tapped?.alert, ServiceOrderAlert.needsAttention);
      expect(tapped?.size, 12);
    });

    testWidgets('Prontos para entrega e Encerradas em 30 dias navegam certos', (
      tester,
    ) async {
      ServiceOrderQuery? tapped;
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: DashboardStatsSection(
              statistics: _statistics(
                entregueTotal: 100,
                entregueLastMonth: 1,
                descartadoTotal: 20,
                descartadoLastMonth: 1,
              ),
              attentionCount: 1,
              clock: () => DateTime(2026, 12, 10, 15, 30),
              onStatTap: (query) => tapped = query,
            ),
          ),
        ),
        surfaceSize: const Size(1440, 1080),
      );

      await tester.tap(find.bySemanticsIdentifier('home.stat.ready'));
      await tester.pump();
      expect(tapped?.status, [StatusEnum.ready]);
      expect(find.textContaining('Aguardando'), findsNothing);

      tapped = null;
      await tester.tap(find.bySemanticsIdentifier('home.stat.closed'));
      await tester.pump();
      expect(tapped?.status, [StatusEnum.delivered, StatusEnum.disposed]);
      expect(tapped?.initialDepartureDate, DateTime(2026, 11, 10));
      expect(tapped?.finalDepartureDate, DateTime(2026, 12, 10));
      expect(tapped?.size, 12);
    });

    testWidgets('pílulas tocáveis têm alvo de toque de 48px', (tester) async {
      ServiceOrderQuery? tapped;
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: DashboardStatsSection(
              statistics: _statistics(),
              attentionCount: 1,
              onStatTap: (query) => tapped = query,
            ),
          ),
        ),
        surfaceSize: const Size(390, 1600),
      );

      final revision = find.bySemanticsIdentifier('home.stat.revision');
      expect(tester.getSize(revision).height, greaterThanOrEqualTo(48));

      // Toque na borda do alvo (fora da pílula desenhada) também navega.
      final rect = tester.getRect(revision);
      await tester.tapAt(Offset(rect.center.dx, rect.top + 2));
      await tester.pump();
      expect(tapped?.revision, isTrue);
    });

    testWidgets('empilha em 390px sem overflow', (tester) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: DashboardStatsSection(
              statistics: _statistics(),
              attentionCount: 1,
              onStatTap: (_) {},
            ),
          ),
        ),
        surfaceSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'no desktop os 4 cards alinham as pílulas abaixo do número na mesma linha',
      (tester) async {
        await pumpAppWidget(
          tester,
          Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: DashboardStatsSection(
                statistics: _statistics(),
                attentionCount: 2,
                onStatTap: (_) {},
              ),
            ),
          ),
          surfaceSize: const Size(1600, 600),
        );

        final novaDy = tester.getCenter(find.text('1 nova')).dy;
        final revisaoDy = tester.getCenter(find.text('1 em revisão')).dy;
        final prontoDy = tester.getCenter(find.text('1 pronto')).dy;
        final entregueDy = tester.getCenter(find.text('1 entregue')).dy;

        expect(revisaoDy, closeTo(novaDy, 0.5));
        expect(prontoDy, closeTo(novaDy, 0.5));
        expect(entregueDy, closeTo(novaDy, 0.5));

        final readyCard = find.bySemanticsIdentifier('home.stat.ready');
        final readyMetric = tester.getBottomLeft(
          find.descendant(of: readyCard, matching: find.text('1')),
        );
        final readyPillTop = tester.getTopLeft(find.text('1 pronto')).dy;
        expect(readyPillTop, greaterThan(readyMetric.dy));
      },
    );
  });
}

DeviceStatistics _statistics({
  int entregueTotal = 10,
  int entregueLastMonth = 1,
  int descartadoTotal = 4,
  int descartadoLastMonth = 1,
}) {
  StatisticsCount count(int total, [int lastMonth = 0]) =>
      StatisticsCount(total: total, lastMonth: lastMonth);
  return DeviceStatistics(
    novo: count(1),
    aguardando: count(1),
    emAndamento: count(1),
    aprovado: count(1),
    naoAprovado: count(1),
    pronto: count(1, 0),
    entregue: count(entregueTotal, entregueLastMonth),
    descartado: count(descartadoTotal, descartadoLastMonth),
    revisao: count(1),
    urgente: count(1),
    lastViewedDevices: const [],
  );
}
