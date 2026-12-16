import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/widgets/service_order/ws_order_card.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../support/fixtures/service_order_fixture.dart';
import '../../support/widget_test_harness.dart';

void main() {
  group('WsOrderCard', () {
    testWidgets('fromSummary mostra OS-<id> sem AP, status, aparelho e datas', (
      tester,
    ) async {
      final order = buildServiceOrderSummary(
        id: 1001,
        customerDeviceId: 501,
        customerDeviceCode: 'AP-501',
        status: StatusEnum.inProgress,
        type: 'Celular',
        brand: 'Samsung',
        model: 'Galaxy S23',
        problem: 'Tela trincada após queda',
        customerName: 'Ana Beatriz Silva',
        entryDate: DateTime(2026, 12, 6, 15, 36),
        warrantyUntil: null,
      );

      await pumpAppWidget(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: WsOrderCard.fromSummary(
              order: order,
              semanticsId: 'home.recentOrder.1001',
              onTap: () {},
            ),
          ),
        ),
      );

      expect(find.text('OS-1001'), findsOneWidget);
      expect(find.textContaining('AP-'), findsNothing);
      expect(find.text('Em andamento'), findsOneWidget);
      expect(find.text('Celular Samsung Galaxy S23'), findsOneWidget);
      expect(find.text('Tela trincada após queda'), findsOneWidget);
      expect(find.text('Ana Beatriz Silva'), findsOneWidget);
      expect(find.text('Entrada: 06/12 15:36'), findsOneWidget);
      expect(find.text('Saída: —'), findsOneWidget);
      expect(find.byIcon(Symbols.person), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('home.recentOrder.1001'),
        findsOneWidget,
      );
    });

    testWidgets('selos compactos só aparecem quando urgente/revisão', (
      tester,
    ) async {
      Future<void> pump({required bool urgent, required bool revision}) async {
        await pumpAppWidget(
          tester,
          Scaffold(
            body: WsOrderCard.fromSummary(
              order: buildServiceOrderSummary(
                urgency: urgent,
                revision: revision,
              ),
              semanticsId: 'home.recentOrder.1',
              onTap: () {},
            ),
          ),
        );
      }

      await pump(urgent: false, revision: false);
      expect(find.byIcon(Symbols.hourglass_top), findsNothing);
      expect(find.byIcon(Symbols.history), findsNothing);
      expect(find.byTooltip('Urgente'), findsNothing);
      expect(find.byTooltip('Em revisão'), findsNothing);

      await pump(urgent: true, revision: false);
      expect(find.byIcon(Symbols.hourglass_top), findsOneWidget);
      expect(find.byTooltip('Urgente'), findsOneWidget);
      expect(find.byIcon(Symbols.history), findsNothing);

      await pump(urgent: false, revision: true);
      expect(find.byIcon(Symbols.history), findsOneWidget);
      expect(find.byTooltip('Em revisão'), findsOneWidget);
      expect(find.byIcon(Symbols.hourglass_top), findsNothing);

      await pump(urgent: true, revision: true);
      expect(find.byIcon(Symbols.hourglass_top), findsOneWidget);
      expect(find.byIcon(Symbols.history), findsOneWidget);
    });

    testWidgets('mostra Saída com data quando a OS tem saída', (tester) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: WsOrderCard.fromSummary(
            order: buildServiceOrderSummary(
              status: StatusEnum.delivered,
              entryDate: DateTime(2026, 12, 1, 14, 5),
              departureDate: DateTime(2026, 12, 3, 10, 15),
            ),
            semanticsId: 'home.recentOrder.1',
            onTap: () {},
          ),
        ),
      );

      expect(find.text('Entrada: 01/12 14:05'), findsOneWidget);
      expect(find.text('Saída: 03/12 10:15'), findsOneWidget);
      expect(find.text('—'), findsNothing);
    });

    testWidgets(
      'opcionais da Fase 3 escondem cliente/aparelho e mostram valor',
      (tester) async {
        final value = Money.fromReais(250);
        await pumpAppWidget(
          tester,
          Scaffold(
            body: WsOrderCard.fromSummary(
              order: buildServiceOrderSummary(
                customerName: 'Cliente Oculto',
                type: 'Celular',
                brand: 'Samsung',
                model: 'Galaxy S23',
                problem: 'Não liga',
              ),
              semanticsId: 'customerDetail.lastOrder',
              onTap: () {},
              showCustomer: false,
              showDevice: false,
              trailingValue: value,
            ),
          ),
        );

        expect(find.text('Cliente Oculto'), findsNothing);
        expect(find.byIcon(Symbols.person), findsNothing);
        expect(find.text('Celular Samsung Galaxy S23'), findsNothing);
        expect(find.text('Não liga'), findsOneWidget);
        expect(find.text(value.toBrCurrency), findsOneWidget);
      },
    );

    testWidgets('showDetails mostra identificação, garantia e valor total', (
      tester,
    ) async {
      Future<void> pump({
        required bool details,
        required bool inWarranty,
        String? label = 'capa azul',
      }) => pumpAppWidget(
        tester,
        Scaffold(
          body: WsOrderCard.fromSummary(
            order: buildServiceOrderSummary(
              label: label,
              serviceValue: Money.fromReais(250),
              budgetFee: Money.fromReais(30),
              warrantyUntil: DateTime(2027, 3, 3),
              inWarranty: inWarranty,
            ),
            semanticsId: 'card',
            onTap: () {},
            showDetails: details,
          ),
        ),
      );

      await pump(details: true, inWarranty: true);
      expect(find.text('Capa azul'), findsOneWidget);
      expect(find.text('Garantia até 03/03/2027'), findsOneWidget);
      expect(find.byIcon(Symbols.verified_user), findsOneWidget);
      final value = find.text(Money.fromReais(280).toBrCurrency);
      expect(value, findsOneWidget);
      expect(
        tester.getCenter(value).dy,
        closeTo(tester.getCenter(find.text('Maria Silva')).dy, 1),
      );

      await pump(details: true, inWarranty: false, label: '  ');
      expect(find.text('Garantia vencida em 03/03/2027'), findsOneWidget);
      expect(find.byIcon(Symbols.gpp_maybe), findsOneWidget);
      expect(find.byIcon(Symbols.label), findsNothing);

      await pump(details: false, inWarranty: true);
      expect(find.text('Capa azul'), findsNothing);
      expect(find.textContaining('Garantia'), findsNothing);
      expect(value, findsNothing);
    });

    testWidgets(
      'sem cliente: valor e seta no rodapé, garantia com texto livre',
      (tester) async {
        await pumpAppWidget(
          tester,
          Scaffold(
            body: WsOrderCard(
              semanticsId: 'card',
              orderNumber: 912,
              status: StatusEnum.delivered,
              problem: 'Troca de barra de LED',
              entryDate: DateTime(2026, 8, 12, 9),
              departureDate: DateTime(2026, 8, 14, 17),
              trailingValue: Money.fromReais(420),
              inWarranty: true,
              warrantyLabel: 'Garantia 90d ativa',
              showCustomer: false,
              showDevice: false,
              showChevron: true,
              onTap: () {},
            ),
          ),
          surfaceSize: const Size(390, 800),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Garantia 90d ativa'), findsOneWidget);
        expect(find.byIcon(Symbols.verified_user), findsOneWidget);
        expect(find.byIcon(Symbols.chevron_right), findsOneWidget);
        expect(find.text(Money.fromReais(420).toBrCurrency), findsOneWidget);
      },
    );

    testWidgets('valor zero e nulo não aparecem', (tester) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: Column(
            children: [
              WsOrderCard.fromSummary(
                order: buildServiceOrderSummary(),
                semanticsId: 'card.null',
                onTap: () {},
              ),
              WsOrderCard.fromSummary(
                order: buildServiceOrderSummary(),
                semanticsId: 'card.zero',
                onTap: () {},
                trailingValue: Money.zero,
              ),
            ],
          ),
        ),
      );

      expect(find.textContaining('R\$'), findsNothing);
    });

    testWidgets(
      'textos longos e status longo cortam com reticências em 320px',
      (tester) async {
        await pumpAppWidget(
          tester,
          Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: WsOrderCard.fromSummary(
                order: buildServiceOrderSummary(
                  id: 123456,
                  status: StatusEnum.waitingApproval,
                  type: 'Celular Smartphone Ultra Premium',
                  brand: 'Samsung',
                  model: 'Galaxy S23 Ultra Enterprise Edition',
                  problem:
                      'Tela trincada após queda muito forte no chão da oficina '
                      'e não liga mais de jeito nenhum',
                  customerName:
                      'Maria Fernanda Silva de Albuquerque Nascimento Costa',
                  label: 'Etiqueta amarela com o nome completo do cliente',
                  serviceValue: Money.fromReais(12345),
                  warrantyUntil: DateTime(2026, 12, 9),
                  urgency: true,
                  revision: true,
                  entryDate: DateTime(2026, 12, 6, 15, 36),
                ),
                semanticsId: 'home.recentOrder.123456',
                showDetails: true,
                onTap: () {},
              ),
            ),
          ),
          surfaceSize: const Size(320, 800),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('OS-123456'), findsOneWidget);
        final problemText = tester.widget<Text>(
          find.text(
            'Tela trincada após queda muito forte no chão da oficina '
            'e não liga mais de jeito nenhum',
          ),
        );
        expect(problemText.maxLines, 1);
        expect(problemText.overflow, TextOverflow.ellipsis);
      },
    );
  });
}
