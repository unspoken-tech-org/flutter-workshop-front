import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/physical_device_card.dart';
import 'package:flutter_workshop_front/widgets/service_order/ws_order_card.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../support/widget_test_harness.dart';

CustomerDeviceSummary _device({
  int id = 1,
  String code = 'AP-0001',
  String typeName = 'Notebook',
  String brandName = 'Dell',
  String modelName = 'Inspiron 15',
  List<CustomerDeviceColor> colors = const [
    CustomerDeviceColor(id: 1, name: 'Preto'),
  ],
  String? label = 'Do escritório',
  String? serialNumber = 'SN-123456',
  String? physicalNotes = 'Tampa riscada',
  int orderCount = 2,
  CustomerDeviceOrderSummary? lastOrder,
  DateTime? warrantyUntil,
  bool? inWarranty,
  bool disposed = false,
  bool hasOpenOrder = false,
  int? openOrderId,
}) {
  return CustomerDeviceSummary(
    id: id,
    code: code,
    customerId: 7,
    typeId: 1,
    typeName: typeName,
    brandId: 1,
    brandName: brandName,
    modelId: 1,
    modelName: modelName,
    colors: colors,
    label: label,
    serialNumber: serialNumber,
    physicalNotes: physicalNotes,
    orderCount: orderCount,
    lastOrder: lastOrder,
    warrantyUntil: warrantyUntil,
    inWarranty: inWarranty,
    disposed: disposed,
    hasOpenOrder: hasOpenOrder,
    openOrderId: openOrderId,
    duplicateCandidateIds: const [],
  );
}

CustomerDeviceOrderSummary _lastOrder({
  int id = 42,
  StatusEnum status = StatusEnum.delivered,
  String problem = 'Não liga',
  Money serviceValue = const Money.fromCents(12000),
  Money budgetFee = Money.zero,
  bool revision = false,
  bool urgency = false,
  int? warrantyDays,
  bool? inWarranty,
}) {
  return CustomerDeviceOrderSummary(
    id: id,
    status: status,
    entryDate: DateTime(2026, 11, 20, 10, 30),
    departureDate: DateTime(2026, 11, 25, 17, 0),
    problem: problem,
    budgetFee: budgetFee,
    serviceValue: serviceValue,
    revision: revision,
    urgency: urgency,
    warrantyDays: warrantyDays,
    inWarranty: inWarranty,
  );
}

Widget _card(
  CustomerDeviceSummary device, {
  bool isExpanded = false,
  bool isLoadingOrders = false,
  List<CustomerDeviceOrderSummary>? expandedOrders,
  AppFailure? ordersError,
  VoidCallback? onRetryOrders,
  VoidCallback? onToggleExpand,
  VoidCallback? onAddSimilar,
}) {
  return Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: PhysicalDeviceCard(
        device: device,
        isExpanded: isExpanded,
        isLoadingOrders: isLoadingOrders,
        expandedOrders: expandedOrders,
        ordersError: ordersError,
        onRetryOrders: onRetryOrders,
        onToggleExpand: onToggleExpand ?? () {},
        onAddSimilar: onAddSimilar ?? () {},
      ),
    ),
  );
}

void main() {
  testWidgets('não exibe Tensão no card do aparelho do cliente', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _card(_device()),
      surfaceSize: const Size(1280, 800),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Tensão'), findsNothing);
    expect(find.textContaining('127V'), findsNothing);
    expect(find.textContaining('Bivolt'), findsNothing);
  });

  testWidgets('título e metadados usam os tokens do DS', (tester) async {
    await pumpAppWidget(
      tester,
      _card(_device()),
      surfaceSize: const Size(1280, 800),
    );

    final title = tester.widget<Text>(
      find.text('Notebook Dell Inspiron 15 (Preto)'),
    );
    expect(
      title.style,
      WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
    );

    expect(
      find.text('Identificação: Do escritório', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.text('Nº de série: SN-123456', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Tampa riscada'), findsOneWidget);
  });

  testWidgets(
    'Última OS usa o card padrão sem cliente/aparelho, com valor e chevron',
    (tester) async {
      await pumpAppWidget(
        tester,
        _card(
          _device(
            lastOrder: _lastOrder(
              id: 1001,
              problem: 'Não liga após queda de energia',
              serviceValue: const Money.fromCents(28000),
              budgetFee: const Money.fromCents(5000),
              urgency: true,
            ),
          ),
        ),
        surfaceSize: const Size(1280, 900),
      );

      expect(find.text('Última OS'), findsOneWidget);
      expect(find.byType(WsOrderCard), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('customerDetail.device.1.lastOrder.1001'),
        findsOneWidget,
      );
      expect(find.text('OS-1001'), findsOneWidget);
      expect(find.text('Não liga após queda de energia'), findsOneWidget);
      expect(find.text(Money.fromReais(330).toBrCurrency), findsOneWidget);
      expect(find.byIcon(Symbols.chevron_right), findsOneWidget);
      expect(find.byIcon(Symbols.person), findsNothing);
      expect(find.text('Notebook Dell Inspiron 15 (Preto)'), findsOneWidget);
    },
  );

  testWidgets('valor zero da OS não aparece na Última OS', (tester) async {
    await pumpAppWidget(
      tester,
      _card(
        _device(
          lastOrder: _lastOrder(
            serviceValue: Money.zero,
            budgetFee: Money.zero,
          ),
        ),
      ),
      surfaceSize: const Size(1280, 800),
    );

    expect(find.text(Money.zero.toBrCurrency), findsNothing);
    expect(find.textContaining('R\$'), findsNothing);
  });

  testWidgets(
    'selos: Na oficina com OS-4 dígitos, garantia ativa/vencida neutra e descartado',
    (tester) async {
      await pumpAppWidget(
        tester,
        _card(
          _device(
            code: 'AP-501',
            hasOpenOrder: true,
            openOrderId: 1001,
            warrantyUntil: DateTime(2027, 2, 22),
            inWarranty: true,
          ),
        ),
        surfaceSize: const Size(1280, 900),
      );

      expect(
        find.bySemanticsIdentifier(
          'customerDetail.device.AP-501.openOrderBadge',
        ),
        findsOneWidget,
      );
      expect(find.text('Na oficina (OS-1001)'), findsOneWidget);
      expect(find.text('Garantia até 22/02/2027'), findsOneWidget);
      final activeWarranty = tester.widget<Text>(
        find.text('Garantia até 22/02/2027'),
      );
      expect(activeWarranty.style?.color, WsColors.success);

      await pumpAppWidget(
        tester,
        _card(
          _device(
            code: 'AP-504',
            hasOpenOrder: true,
            openOrderId: 42,
            warrantyUntil: DateTime(2026, 6, 14),
            inWarranty: false,
          ),
        ),
        surfaceSize: const Size(1280, 900),
      );
      expect(find.text('Na oficina (OS-0042)'), findsOneWidget);
      expect(find.text('Garantia vencida em 14/06/2026'), findsOneWidget);
      final expiredWarranty = tester.widget<Text>(
        find.text('Garantia vencida em 14/06/2026'),
      );
      expect(expiredWarranty.style?.color, WsColors.textSecondary);
      expect(expiredWarranty.style?.color, isNot(WsColors.danger));

      await pumpAppWidget(
        tester,
        _card(_device(code: 'AP-502', disposed: true)),
        surfaceSize: const Size(1280, 900),
      );
      expect(
        find.bySemanticsIdentifier(
          'customerDetail.device.AP-502.disposedBadge',
        ),
        findsOneWidget,
      );
      expect(find.text('Descartado'), findsOneWidget);
    },
  );

  testWidgets(
    'botão expandir usa Histórico/Recolher, ícone history e contador em caixa',
    (tester) async {
      await pumpAppWidget(
        tester,
        _card(_device(orderCount: 3, lastOrder: _lastOrder())),
        surfaceSize: const Size(1280, 800),
      );

      expect(find.text('Histórico'), findsOneWidget);
      expect(find.text('Recolher'), findsNothing);
      expect(find.text('Ver todas as OS (3)'), findsNothing);
      expect(
        find.bySemanticsIdentifier(
          'customerDetail.device.AP-0001.toggleExpand',
        ),
        findsOneWidget,
      );
      expect(find.text('3'), findsOneWidget);
      expect(find.byIcon(Symbols.history), findsOneWidget);

      await pumpAppWidget(
        tester,
        _card(
          _device(orderCount: 3),
          isExpanded: true,
          expandedOrders: [
            _lastOrder(id: 1001),
            _lastOrder(id: 912),
            _lastOrder(id: 755),
          ],
        ),
        surfaceSize: const Size(1280, 1200),
      );
      expect(find.text('Recolher'), findsOneWidget);
      expect(find.text('Histórico'), findsNothing);
    },
  );

  testWidgets(
    'histórico expandido mostra título, cards padrão, garantia e oculta zero',
    (tester) async {
      final orders = [
        _lastOrder(
          id: 1001,
          problem: 'Não liga após queda de energia',
          serviceValue: const Money.fromCents(28000),
          budgetFee: const Money.fromCents(5000),
          urgency: true,
        ),
        _lastOrder(
          id: 912,
          status: StatusEnum.delivered,
          problem: 'Troca de barra de LED',
          serviceValue: const Money.fromCents(42000),
          inWarranty: true,
          warrantyDays: 90,
        ),
        _lastOrder(
          id: 755,
          status: StatusEnum.disposed,
          problem: 'Cavidade oxidada sem conserto',
          serviceValue: Money.zero,
          budgetFee: Money.zero,
        ),
      ];

      await pumpAppWidget(
        tester,
        _card(
          _device(code: 'AP-501', orderCount: 3),
          isExpanded: true,
          expandedOrders: orders,
        ),
        surfaceSize: const Size(1280, 1600),
      );

      expect(find.text('Histórico completo de OS (3)'), findsOneWidget);
      expect(find.byType(WsOrderCard), findsNWidgets(3));
      expect(
        find.bySemanticsIdentifier('customerDetail.orderItem.1001'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('customerDetail.orderItem.912'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('customerDetail.orderItem.755'),
        findsOneWidget,
      );
      expect(find.text('Garantia 90d ativa'), findsOneWidget);
      expect(find.text(Money.fromReais(0).toBrCurrency), findsNothing);
      // A garantia fica abaixo do problema (dentro do corpo do card), não ao
      // lado do número da OS.
      final problemRect = tester.getRect(find.text('Troca de barra de LED'));
      final warrantyRect = tester.getRect(find.text('Garantia 90d ativa'));
      expect(warrantyRect.top, greaterThan(problemRect.bottom - 1));
    },
  );

  testWidgets('histórico mostra "Garantia ativa" quando a OS não traz prazo', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _card(
        _device(orderCount: 1),
        isExpanded: true,
        expandedOrders: [_lastOrder(id: 912, inWarranty: true)],
      ),
      surfaceSize: const Size(1280, 1000),
    );

    expect(find.text('Garantia ativa'), findsOneWidget);
    expect(find.textContaining('Garantia 90d'), findsNothing);
  });

  testWidgets('histórico carregando mostra progresso dentro do painel', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _card(_device(orderCount: 2), isExpanded: true, isLoadingOrders: true),
      surfaceSize: const Size(1280, 1000),
    );

    expect(find.text('Histórico completo de OS (2)'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(WsOrderCard), findsNothing);
  });

  testWidgets('erro ao carregar histórico mostra faixa e ação de retry', (
    tester,
  ) async {
    var retried = false;
    await pumpAppWidget(
      tester,
      _card(
        _device(code: 'AP-501', orderCount: 2),
        isExpanded: true,
        ordersError: const NetworkFailure(shownGlobally: true),
        onRetryOrders: () => retried = true,
      ),
      surfaceSize: const Size(1280, 1000),
    );

    expect(
      find.bySemanticsIdentifier('customerDetail.device.AP-501.historyError'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Não foi possível carregar o histórico completo de OS do aparelho.',
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.bySemanticsIdentifier('customerDetail.device.AP-501.retryHistory'),
    );
    expect(retried, isTrue);
  });

  testWidgets('Clonar Aparelho usa devices_other e mantém tooltip/regra', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _card(_device()),
      surfaceSize: const Size(1280, 800),
    );

    expect(find.text('Clonar Aparelho'), findsOneWidget);
    expect(find.byIcon(Symbols.devices_other), findsOneWidget);
    expect(find.byIcon(Symbols.content_copy), findsNothing);
    expect(
      find.byTooltip(
        'Cadastra um novo aparelho físico com o mesmo tipo, marca e modelo',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('customerDetail.device.AP-0001.addSimilar'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('customerDetail.device.AP-0001.newOrder'),
      findsNothing,
    );
    // O rodapé do card só oferece o clone do aparelho; a Nova OS fica no
    // cabeçalho da seção "Aparelhos do Cliente".
    expect(find.text('Nova OS'), findsNothing);
  });

  testWidgets('não mostra metadados vazios', (tester) async {
    await pumpAppWidget(
      tester,
      _card(_device(label: null, serialNumber: '   ', physicalNotes: null)),
      surfaceSize: const Size(1280, 800),
    );

    expect(find.textContaining('Identificação:'), findsNothing);
    expect(find.textContaining('Nº de série:'), findsNothing);
  });

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    for (final scale in const [1.0, 1.25]) {
      testWidgets(
        'sem overflow em ${size.width.round()}px com escala $scale, textos longos',
        (tester) async {
          final longDevice = _device(
            code: 'AP-100001',
            typeName: 'Televisor',
            brandName: 'Samsung',
            modelName:
                'UN50AU7700 QLED 4K Smart TV com painel antirreflexo de grande porte',
            colors: const [
              CustomerDeviceColor(id: 1, name: 'Preto'),
              CustomerDeviceColor(id: 2, name: 'Inox Escovado'),
            ],
            label:
                'Sala de estar principal do apartamento da família no centro',
            serialNumber: 'SN-TV-998877-ABCDEFGHIJKLMNOPQRSTUVWXYZ-1234567890',
            physicalNotes:
                'Pequeno risco na moldura inferior direita e na base, com '
                'observação longa para testar quebra de linha sem estouro.',
            orderCount: 2,
            hasOpenOrder: true,
            openOrderId: 1001,
            warrantyUntil: DateTime(2027, 2, 22),
            inWarranty: true,
            lastOrder: _lastOrder(
              id: 1001,
              problem:
                  'Não liga após queda de energia elétrica na tomada da sala',
              serviceValue: const Money.fromCents(28000),
              budgetFee: const Money.fromCents(5000),
              urgency: true,
              revision: true,
            ),
          );

          await pumpAppWidget(
            tester,
            _card(
              longDevice,
              isExpanded: true,
              expandedOrders: [
                _lastOrder(
                  id: 1001,
                  problem:
                      'Não liga após queda de energia elétrica na tomada da sala',
                  serviceValue: const Money.fromCents(28000),
                  budgetFee: const Money.fromCents(5000),
                  urgency: true,
                  revision: true,
                ),
                _lastOrder(
                  id: 912,
                  problem: 'Troca de barra de LED com garantia ativa',
                  serviceValue: const Money.fromCents(42000),
                  inWarranty: true,
                  warrantyDays: 90,
                ),
              ],
            ),
            surfaceSize: size,
            textScaler: TextScaler.linear(scale),
          );
          await tester.pumpAndSettle();

          expect(find.text('AP-100001'), findsOneWidget);
          expect(find.text('Clonar Aparelho'), findsOneWidget);
          expect(find.text('Recolher'), findsOneWidget);
          expect(
            find.bySemanticsIdentifier(
              'customerDetail.device.AP-100001.toggleExpand',
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
