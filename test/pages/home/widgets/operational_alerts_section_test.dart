import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/device_statistics/operational_alerts.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/home/widgets/operational_alerts_section.dart';

import '../../../support/widget_test_harness.dart';

void main() {
  group('OperationalAlertsSection', () {
    testWidgets('contagem zero mostra "Tudo em dia" no título e 0 nas linhas', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: OperationalAlertsSection(
              alerts: const OperationalAlerts(
                thresholds: AlertThresholds(readyDays: 10, noContactDays: 3),
              ),
              onAlertTap: (_) {},
            ),
          ),
        ),
        surfaceSize: const Size(1440, 1080),
      );

      expect(find.text('Tudo em dia'), findsOneWidget);
      expect(find.text('Em dia'), findsNothing);
      expect(find.text('0'), findsNWidgets(2));
      expect(find.text('Prontos para retirada'), findsOneWidget);
      expect(find.text('Sem retorno ao cliente'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('home.alert.readyAwaitingPickup'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('home.alert.withoutContact'),
        findsOneWidget,
      );
    });

    testWidgets('exibe contagens e limiares recebidos da API', (tester) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: OperationalAlertsSection(
              alerts: _alerts(),
              onAlertTap: (_) {},
            ),
          ),
        ),
        surfaceSize: const Size(1440, 1080),
      );

      expect(find.text('Alertas operacionais'), findsOneWidget);
      expect(find.text('Prontos para retirada'), findsOneWidget);
      expect(find.text('Sem retirada há mais de 10 dias'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Sem retorno ao cliente'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('2 aguardando · 3 não aprovados (+3d)'), findsOneWidget);
      expect(find.text('Tudo em dia'), findsNothing);
      expect(
        find.bySemanticsIdentifier('home.alert.readyAwaitingPickup'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('home.alert.withoutContact'),
        findsOneWidget,
      );
    });

    testWidgets('não mostra "Tudo em dia" quando só um alerta está zerado', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: OperationalAlertsSection(
              alerts: const OperationalAlerts(
                readyAwaitingPickupCount: 0,
                withoutContactCount: 1,
              ),
              onAlertTap: (_) {},
            ),
          ),
        ),
        surfaceSize: const Size(1440, 1080),
      );

      expect(find.text('Tudo em dia'), findsNothing);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('cada card abre a listagem com o alerta correspondente', (
      tester,
    ) async {
      ServiceOrderQuery? tapped;
      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: OperationalAlertsSection(
              alerts: _alerts(),
              onAlertTap: (query) => tapped = query,
            ),
          ),
        ),
        surfaceSize: const Size(1440, 1080),
      );

      await tester.tap(
        find.bySemanticsIdentifier('home.alert.readyAwaitingPickup'),
      );
      await tester.pump();
      expect(tapped?.alert, ServiceOrderAlert.readyAwaitingPickup);

      await tester.tap(find.bySemanticsIdentifier('home.alert.withoutContact'));
      await tester.pump();
      expect(tapped?.alert, ServiceOrderAlert.withoutContact);
    });
  });
}

OperationalAlerts _alerts() {
  return const OperationalAlerts(
    readyAwaitingPickupCount: 4,
    withoutContactCount: 5,
    withoutContactWaitingCount: 2,
    withoutContactNotApprovedCount: 3,
    averageRepairDays: 4.2,
    thresholds: AlertThresholds(readyDays: 10, noContactDays: 3),
  );
}
