import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_filter_panel.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/qr_scanner_page.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_sort_pills.dart';
import 'package:flutter_workshop_front/widgets/service_order/ws_order_card.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../support/fakes/fake_catalog_repository.dart';
import '../../../support/fakes/fake_qr_scanner.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fixtures/service_order_fixture.dart';
import '../../../support/widget_test_harness.dart';

const _subtitle = 'Busque por OS, aparelho, cliente, documento ou telefone';
const _title = 'Ordens de serviço';

List<ServiceOrderSummary> _items(
  int count, {
  int from = 1,
  String? customerName,
}) => [
  for (var i = from; i < from + count; i++)
    buildServiceOrderSummary(id: i, customerName: customerName ?? 'Cliente $i'),
];

FakeServiceOrderRepository _repo({
  List<ServiceOrderSummary> items = const [],
  int totalElements = 8,
  bool last = true,
  List<ServiceOrderQuery>? queries,
  Future<Result<Page<ServiceOrderSummary>>> Function(ServiceOrderQuery query)?
  handler,
}) {
  return FakeServiceOrderRepository()
    ..onList = (query) async {
      queries?.add(query);
      if (handler != null) return handler(query);
      return Ok(
        buildPage(items, size: 12, totalElements: totalElements, last: last),
      );
    };
}

/// Espera sem `pumpAndSettle`: o spinner do rodapé anima para sempre enquanto
/// houver próxima página.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _pumpPage(
  WidgetTester tester,
  FakeServiceOrderRepository orders, {
  Size size = const Size(411, 891),
  TextScaler? textScaler,
  ServiceOrderQuery? initialQuery,
}) async {
  configureDesktopTestViewport(tester, size: size);
  final router = GoRouter(
    initialLocation: '/service-orders',
    routes: [
      GoRoute(
        path: '/service-orders',
        name: ServiceOrdersListPage.route,
        builder: (_, _) => ServiceOrdersListPage(
          initialQuery: initialQuery ?? const ServiceOrderQuery(size: 12),
        ),
      ),
      GoRoute(
        path: '/service-orders/new',
        name: 'new_service_order',
        builder: (_, _) => const Scaffold(body: Text('nova os')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ServiceOrderRepository>.value(value: orders),
        Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
        ChangeNotifierProvider(create: (_) => WsDrawerController()),
      ],
      child: MaterialApp.router(
        theme: WsTheme.light(disablePageTransitions: true),
        routerConfig: router,
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
      ),
    ),
  );
  await _settle(tester);
}

/// Lista dentro de um [GoRouter], com o leitor de QR e câmera falsos.
Future<GoRouter> _pumpRoutedPage(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  configureDesktopTestViewport(tester, size: size);
  final router = GoRouter(
    initialLocation: '/service-orders',
    routes: [
      GoRoute(
        path: '/service-orders',
        name: ServiceOrdersListPage.route,
        builder: (_, _) => const ServiceOrdersListPage(),
      ),
      GoRoute(
        path: '/service-orders/scan-qr',
        name: QrScannerPage.route,
        builder: (_, _) => QrScannerPage(
          cameraFactory: FakeQrCamera.new,
          permissionGate: FakeCameraPermissionGate(),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ServiceOrderRepository>.value(value: _repo(items: _items(3))),
        Provider<CatalogRepository>.value(value: FakeCatalogRepository()),
        ChangeNotifierProvider(create: (_) => WsDrawerController()),
      ],
      child: MaterialApp.router(
        theme: WsTheme.light(disablePageTransitions: true),
        routerConfig: router,
      ),
    ),
  );
  await _settle(tester);
  return router;
}

TextEditingController _searchController(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).controller;

bool _searchHasFocus(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

void main() {
  group('layout compacto (menos de 800 px)', () {
    testWidgets(
      'sem leitor de QR (fora do celular): busca na linha fixa e Nova OS no FAB',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await _pumpPage(
          tester,
          _repo(items: _items(3)),
          size: const Size(390, 844),
        );

        expect(find.text(_title), findsNothing);
        expect(find.byType(AppBar), findsNothing);
        expect(find.bySemanticsIdentifier('ordersList.search'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('ordersList.readQrButton'),
          findsNothing,
        );
        final fab = find.bySemanticsIdentifier('ordersList.newOrderButton');
        expect(fab, findsOneWidget);
        expect(find.text('Nova OS'), findsNothing);
        final navTop = tester
            .getRect(find.bySemanticsIdentifier('drawer.more'))
            .top;
        expect(tester.getRect(fab).bottom, lessThanOrEqualTo(navTop));

        await tester.tap(fab);
        await _settle(tester);
        expect(find.text('nova os'), findsOneWidget);
        debugDefaultTargetPlatformOverride = null;
      },
    );

    testWidgets(
      'no celular: busca + Ler QR na mesma linha, sem título, FAB e rótulos curtos',
      (tester) async {
        await _pumpPage(
          tester,
          _repo(items: _items(3)),
          size: const Size(390, 844),
        );

        expect(find.text(_title), findsNothing);
        expect(find.byType(AppBar), findsNothing);
        expect(find.bySemanticsIdentifier('drawer.home'), findsOneWidget);
        final search = find.bySemanticsIdentifier('ordersList.search');
        final readQr = find.bySemanticsIdentifier('ordersList.readQrButton');
        expect(search, findsOneWidget);
        expect(readQr, findsOneWidget);
        expect(find.text('Ler QR'), findsOneWidget);
        expect(
          (tester.getCenter(search).dy - tester.getCenter(readQr).dy).abs(),
          lessThan(4),
        );
        expect(
          tester.getRect(search).right,
          lessThan(tester.getRect(readQr).left),
        );
        expect(
          find.bySemanticsIdentifier('ordersList.newOrderButton'),
          findsOneWidget,
        );
        expect(find.text(_subtitle), findsNothing);
        expect(find.text('Abertas'), findsOneWidget);
        expect(find.text('Apenas OS abertas'), findsNothing);
        expect(find.textContaining(RegExp(r'\(\d+\)')), findsNothing);
        expect(find.text('Ordenar:'), findsNothing);
        expect(find.text('8 OS'), findsOneWidget);
      },
    );

    testWidgets('abaixo de 800 px (799) o layout é o compacto', (tester) async {
      await _pumpPage(
        tester,
        _repo(items: _items(3)),
        size: const Size(799, 891),
      );

      expect(find.text(_subtitle), findsNothing);
      expect(find.text('Ordenar:'), findsNothing);
    });

    testWidgets('o segundo card cabe inteiro na tela de 411x891 sem rolar', (
      tester,
    ) async {
      await _pumpPage(tester, _repo(items: _items(3)));

      final viewport = tester.getRect(find.byType(CustomScrollView));
      final secondCard = tester.getRect(
        find.bySemanticsIdentifier('ordersList.card.2'),
      );
      expect(secondCard.bottom, lessThanOrEqualTo(viewport.bottom));
    });

    testWidgets(
      'ao rolar, filtros saem da tela e busca + Ler QR ficam fixos no topo',
      (tester) async {
        await _pumpPage(
          tester,
          _repo(items: _items(12), totalElements: 12),
          size: const Size(390, 844),
        );

        final viewport = tester.getRect(find.byType(CustomScrollView));
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
        await _settle(tester);

        final search = find.bySemanticsIdentifier('ordersList.search');
        final readQr = find.bySemanticsIdentifier('ordersList.readQrButton');
        expect(tester.getRect(search).top, closeTo(viewport.top + 16, 4));
        expect(tester.getRect(readQr).top, closeTo(viewport.top + 15.5, 4));
        expect(
          tester.getRect(search).right,
          lessThan(tester.getRect(readQr).left),
        );
        expect(find.text(_title), findsNothing);
        expect(
          find.bySemanticsIdentifier('ordersList.quick.onlyOpen'),
          findsNothing,
        );

        await tester.tap(search);
        await _settle(tester);
        expect(_searchHasFocus(tester), isTrue);
      },
    );

    testWidgets(
      'filtro rápido, ordenação e filtros em bottom sheet funcionam no compacto',
      (tester) async {
        final handle = tester.ensureSemantics();
        final queries = <ServiceOrderQuery>[];
        await _pumpPage(
          tester,
          _repo(items: _items(3), queries: queries),
          size: const Size(390, 844),
        );

        await tester.tap(
          find.bySemanticsIdentifier('ordersList.quick.onlyOpen'),
        );
        await _settle(tester);
        expect(
          queries.last.status.toSet(),
          equals(OrdersListFilterState.openStatuses),
        );

        await tester.tap(
          find.bySemanticsIdentifier('ordersList.quick.urgency'),
        );
        await _settle(tester);
        expect(queries.last.urgency, isTrue);

        await tester.tap(
          find.bySemanticsIdentifier('ordersList.sortPill.customerName'),
        );
        await _settle(tester);
        expect(queries.last.sort, startsWith('name,'));

        final advanced = find.bySemanticsIdentifier(
          'ordersList.advancedButton',
        );
        expect(find.text('Filtros'), findsOneWidget);
        expect(tester.getSemantics(advanced).label, 'Filtros avançados (2)');
        expect(find.byTooltip('Filtros avançados'), findsOneWidget);

        await tester.ensureVisible(advanced);
        await _settle(tester);
        await tester.tap(advanced);
        await _settle(tester);
        expect(find.text('Filtros Avançados'), findsOneWidget);
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.text('Aplicar filtros'), findsNothing);

        // Cada filtro vale imediatamente ao tocar, sem botão de aplicar.
        final disposedChip = find.bySemanticsIdentifier(
          'ordersList.panel.statusChip.DESCARTADO',
        );
        await tester.ensureVisible(disposedChip);
        await tester.tap(disposedChip);
        await _settle(tester);
        expect(queries.last.status, contains(StatusEnum.disposed));
        expect(find.text('Filtros Avançados'), findsOneWidget);

        // O switch também aplica na hora.
        final urgencySwitch = find.descendant(
          of: find.bySemanticsIdentifier('ordersList.panel.urgency'),
          matching: find.byType(Switch),
        );
        await tester.ensureVisible(urgencySwitch);
        await tester.tap(urgencySwitch);
        await _settle(tester);
        expect(queries.last.urgency, isNull);

        await tester.tap(
          find.bySemanticsIdentifier('ordersList.sideSheet.close'),
        );
        await _settle(tester);
        expect(find.text('Filtros Avançados'), findsNothing);

        // Reabre e fecha arrastando.
        await tester.tap(advanced);
        await _settle(tester);
        expect(find.text('Filtros Avançados'), findsOneWidget);
        await tester.drag(find.text('Filtros Avançados'), const Offset(0, 400));
        await _settle(tester);
        expect(find.text('Filtros Avançados'), findsNothing);
        handle.dispose();
      },
    );

    testWidgets('rolagem infinita carrega a página seguinte no compacto', (
      tester,
    ) async {
      final queries = <ServiceOrderQuery>[];
      await _pumpPage(
        tester,
        _repo(
          queries: queries,
          totalElements: 24,
          last: false,
          handler: (query) async => Ok(
            buildPage(
              query.page == 0 ? _items(12) : _items(12, from: 13),
              page: query.page,
              size: 12,
              totalElements: 24,
              last: query.page != 0,
            ),
          ),
        ),
      );

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
      await _settle(tester);

      expect(queries.map((q) => q.page), contains(1));
      expect(find.bySemanticsIdentifier('ordersList.card.13'), findsOneWidget);
    });

    testWidgets('erro ao carregar mais mostra o rodapé de tentar de novo', (
      tester,
    ) async {
      var failing = true;
      await _pumpPage(
        tester,
        _repo(
          totalElements: 24,
          last: false,
          handler: (query) async {
            if (query.page == 0) {
              return Ok(buildPage(_items(12), totalElements: 24, last: false));
            }
            if (failing) return const Err(NetworkFailure());
            return Ok(
              buildPage(
                _items(12, from: 13),
                page: 1,
                size: 12,
                totalElements: 24,
                last: true,
              ),
            );
          },
        ),
      );

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
      await _settle(tester);
      expect(find.text('Não foi possível carregar mais OS.'), findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);

      failing = false;
      await tester.tap(find.text('Tentar novamente'));
      await _settle(tester);
      expect(find.bySemanticsIdentifier('ordersList.card.13'), findsOneWidget);
    });

    testWidgets(
      'digitar na busca recarrega e preserva texto e foco; 700 para 1200 px preserva o texto',
      (tester) async {
        final queries = <ServiceOrderQuery>[];
        await _pumpPage(
          tester,
          _repo(items: _items(3), queries: queries),
          size: const Size(700, 891),
        );

        await tester.enterText(find.byType(EditableText), 'Ana');
        await _settle(tester);
        expect(queries.last.q, 'Ana');
        expect(_searchController(tester).text, 'Ana');
        expect(_searchHasFocus(tester), isTrue);

        tester.view.physicalSize = const Size(1200, 891);
        await _settle(tester);
        expect(find.text(_subtitle), findsOneWidget);
        expect(_searchController(tester).text, 'Ana');
        expect(_searchHasFocus(tester), isTrue);
      },
    );

    testWidgets('carregando mantém busca e filtros visíveis, sem título', (
      tester,
    ) async {
      final completer = Completer<Result<Page<ServiceOrderSummary>>>();
      await _pumpPage(tester, _repo(handler: (_) => completer.future));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Carregando...'), findsOneWidget);
      expect(find.text(_title), findsNothing);
      expect(find.bySemanticsIdentifier('ordersList.search'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('ordersList.quick.onlyOpen'),
        findsOneWidget,
      );

      completer.complete(
        Ok(buildPage<ServiceOrderSummary>([], totalElements: 0, last: true)),
      );
      await _settle(tester);
    });

    testWidgets('vazio mostra mensagem, 0 OS e mantém busca, sem título', (
      tester,
    ) async {
      await _pumpPage(tester, _repo(items: const [], totalElements: 0));

      expect(find.text('Nenhuma ordem de serviço encontrada'), findsOneWidget);
      expect(find.text('0 OS'), findsOneWidget);
      expect(find.text(_title), findsNothing);
      expect(find.bySemanticsIdentifier('ordersList.search'), findsOneWidget);
      expect(find.bySemanticsIdentifier('ordersList.retry'), findsNothing);
      expect(
        find.text('Não foi possível carregar as ordens de serviço.'),
        findsNothing,
      );
    });

    testWidgets('contagem fica acima das pílulas de ordenação, sem encostar', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        _repo(items: _items(3), totalElements: 123456),
        size: const Size(360, 800),
        textScaler: const TextScaler.linear(1.25),
      );

      final count = tester.getRect(find.text('123456 OS'));
      final pills = tester.getRect(
        find.byType(WsSortPills<ServiceOrderSortField>),
      );
      expect(pills.top, greaterThanOrEqualTo(count.bottom + 8 - 0.5));
      expect(pills.left, closeTo(16, 0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '390x844 com fonte 1.3x: lista e bottom sheet de filtros sem overflow',
      (tester) async {
        await _pumpPage(
          tester,
          _repo(
            items: _items(
              8,
              customerName: 'Maria Aparecida de Souza Oliveira Pereira Junior',
            ),
            totalElements: 8,
          ),
          size: const Size(390, 844),
          textScaler: const TextScaler.linear(1.3),
        );

        final advanced = find.bySemanticsIdentifier(
          'ordersList.advancedButton',
        );
        await tester.ensureVisible(advanced);
        await _settle(tester);
        await tester.tap(advanced);
        await _settle(tester);
        expect(find.text('Filtros Avançados'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.bySemanticsIdentifier('ordersList.sideSheet.close'),
        );
        await _settle(tester);
        final urgency = find.bySemanticsIdentifier('ordersList.quick.urgency');
        await tester.ensureVisible(urgency);
        await _settle(tester);
        await tester.tap(urgency);
        await _settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsIdentifier('ordersList.card.1'), findsOneWidget);
      },
    );

    for (final width in [360.0, 411.0]) {
      for (final scale in [1.0, 1.25]) {
        testWidgets(
          'sem estouro de layout em ${width.toInt()} px com fonte ${scale.toStringAsFixed(2)}',
          (tester) async {
            await _pumpPage(
              tester,
              _repo(
                items: _items(
                  8,
                  customerName:
                      'Maria Aparecida de Souza Oliveira Pereira Junior',
                ),
                totalElements: 8,
              ),
              size: Size(width, 800),
              textScaler: TextScaler.linear(scale),
            );

            await tester.tap(
              find.bySemanticsIdentifier('ordersList.quick.urgency'),
            );
            await _settle(tester);

            expect(tester.takeException(), isNull);
            expect(
              find.bySemanticsIdentifier('ordersList.card.1'),
              findsOneWidget,
            );
          },
        );
      }
    }
  });

  group('Ler QR', () {
    for (final platform in [TargetPlatform.iOS, TargetPlatform.linux]) {
      testWidgets('não aparece em ${platform.name} (só no app Android)', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await _pumpPage(tester, _repo(items: _items(3)));

        expect(find.text(_title), findsNothing);
        expect(
          find.bySemanticsIdentifier('ordersList.readQrButton'),
          findsNothing,
        );
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('a partir de 800 px não aparece', (tester) async {
      await _pumpPage(
        tester,
        _repo(items: _items(3)),
        size: const Size(800, 900),
      );

      expect(
        find.bySemanticsIdentifier('ordersList.readQrButton'),
        findsNothing,
      );
    });

    testWidgets('abre o leitor; Buscar manualmente volta com foco na busca', (
      tester,
    ) async {
      await _pumpRoutedPage(tester);
      expect(_searchHasFocus(tester), isFalse);

      await tester.tap(find.bySemanticsIdentifier('ordersList.readQrButton'));
      await _settle(tester);
      expect(
        find.bySemanticsIdentifier('qrScanner.searchManually'),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsIdentifier('qrScanner.searchManually'));
      await _settle(tester);

      expect(find.bySemanticsIdentifier('drawer.home'), findsOneWidget);
      expect(find.text(_title), findsNothing);
      expect(
        find.bySemanticsIdentifier('qrScanner.searchManually'),
        findsNothing,
      );
      expect(_searchHasFocus(tester), isTrue);
    });
  });

  group('layout de tela larga (800 px ou mais)', () {
    for (final width in [800.0, 1000.0, 1920.0]) {
      testWidgets(
        '${width.toInt()} px mantém subtítulo, "Apenas OS abertas" e "Ordenar:"',
        (tester) async {
          await _pumpPage(
            tester,
            _repo(items: _items(3)),
            size: Size(width, 891),
          );

          expect(find.text(_subtitle), findsOneWidget);
          expect(find.text('Apenas OS abertas'), findsOneWidget);
          expect(find.text('Ordenar:'), findsOneWidget);
        },
      );
    }

    testWidgets('grade com 1 coluna em 600 px, 2 em 1000 px e 3 em 1400 px', (
      tester,
    ) async {
      Future<void> expectColumns(double width, int columns) async {
        await _pumpPage(
          tester,
          _repo(items: _items(9), totalElements: 9),
          size: Size(width, 1200),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(WsOrderCard), findsWidgets);

        final first = tester.getRect(
          find.bySemanticsIdentifier('ordersList.card.1'),
        );
        final second = columns > 1
            ? tester.getRect(find.bySemanticsIdentifier('ordersList.card.2'))
            : null;
        final nextRow = tester.getRect(
          find.bySemanticsIdentifier('ordersList.card.${columns + 1}'),
        );

        if (columns == 1) {
          expect(nextRow.left, closeTo(first.left, 0.5));
          expect(nextRow.top, greaterThan(first.bottom));
        } else {
          expect(second!.top, closeTo(first.top, 0.5));
          expect(second.left, greaterThan(first.right));
          expect(nextRow.top, greaterThan(first.bottom));
          if (columns == 3) {
            final third = tester.getRect(
              find.bySemanticsIdentifier('ordersList.card.3'),
            );
            expect(third.top, closeTo(first.top, 0.5));
            expect(third.left, greaterThan(second.left));
          }
        }
      }

      await expectColumns(600, 1);
      await expectColumns(1000, 2);
      await expectColumns(1400, 3);
    });

    testWidgets('no desktop a busca fica fixa e os filtros rolam', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        _repo(items: _items(30), totalElements: 30),
        size: const Size(1280, 800),
      );
      final search = find.bySemanticsIdentifier('ordersList.search');
      final field = find.descendant(
        of: search,
        matching: find.byType(EditableText),
      );
      await tester.tap(field);
      await tester.pumpAndSettle();
      final before = tester.getRect(field);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
      await tester.pumpAndSettle();

      expect(tester.getRect(field), before);
      expect(tester.widget<EditableText>(field).focusNode.hasFocus, isTrue);
      expect(
        find.bySemanticsIdentifier('ordersList.quick.urgency').hitTestable(),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('mostra o placeholder novo e não exibe etiqueta de busca', (
      tester,
    ) async {
      final queries = <ServiceOrderQuery>[];
      await _pumpPage(
        tester,
        _repo(items: _items(3), queries: queries),
        size: const Size(1000, 900),
      );

      expect(
        find.text(
          'Buscar por AP/OS, cliente, CPF/CNPJ, telefone, tipo ou marca',
        ),
        findsOneWidget,
      );

      await tester.enterText(find.byType(EditableText), 'AP-0501');
      await _settle(tester);

      expect(queries.last.q, 'AP-0501');
      expect(find.text('Aparelho AP-0501'), findsNothing);
      expect(find.textContaining('Aparelho'), findsNothing);
    });

    testWidgets(
      'etiqueta de filtro ativo remove só aquele filtro e Limpar limpa todos',
      (tester) async {
        final queries = <ServiceOrderQuery>[];
        await _pumpPage(
          tester,
          _repo(items: _items(3), queries: queries),
          size: const Size(1000, 900),
        );

        await tester.enterText(find.byType(EditableText), 'Ana');
        await _settle(tester);
        expect(queries.last.q, 'Ana');

        await tester.tap(
          find.bySemanticsIdentifier('ordersList.quick.urgency'),
        );
        await _settle(tester);
        await tester.tap(
          find.bySemanticsIdentifier('ordersList.quick.revision'),
        );
        await _settle(tester);

        final advanced = find.bySemanticsIdentifier(
          'ordersList.advancedButton',
        );
        await tester.ensureVisible(advanced);
        await tester.tap(advanced);
        await _settle(tester);
        final readyChip = find.bySemanticsIdentifier(
          'ordersList.panel.statusChip.PRONTO',
        );
        await tester.ensureVisible(readyChip);
        await tester.tap(readyChip);
        await _settle(tester);
        expect(find.text('Aplicar filtros'), findsNothing);
        await tester.tap(
          find.bySemanticsIdentifier('ordersList.sideSheet.close'),
        );
        await _settle(tester);

        expect(find.text('Urgentes'), findsWidgets);
        expect(find.text('Em revisão'), findsWidgets);
        expect(find.text('Status: Pronto'), findsOneWidget);

        await tester.tap(
          find.bySemanticsIdentifier('ordersList.activeFilter.urgency.remove'),
        );
        await _settle(tester);

        expect(queries.last.q, 'Ana');
        expect(queries.last.urgency, isNull);
        expect(queries.last.revision, isTrue);
        expect(queries.last.status, contains(StatusEnum.ready));
        expect(find.text('Status: Pronto'), findsOneWidget);
        expect(find.text('Em revisão'), findsWidgets);

        await tester.tap(
          find.bySemanticsIdentifier('ordersList.strip.clearAll'),
        );
        await _settle(tester);

        expect(queries.last.q, 'Ana');
        expect(queries.last.urgency, isNull);
        expect(queries.last.revision, isNull);
        expect(queries.last.status, isEmpty);
        expect(find.text('Status: Pronto'), findsNothing);
        expect(find.text('Em revisão'), findsNWidgets(1));
      },
    );

    testWidgets(
      'período de encerramento da Home vira chip removível e Limpar o limpa',
      (tester) async {
        final queries = <ServiceOrderQuery>[];
        await _pumpPage(
          tester,
          _repo(items: _items(3), queries: queries),
          size: const Size(1000, 900),
          initialQuery: ServiceOrderQuery(
            status: const [StatusEnum.delivered, StatusEnum.disposed],
            initialDepartureDate: DateTime(2026, 11, 10),
            finalDepartureDate: DateTime(2026, 12, 10),
            size: 12,
          ),
        );

        expect(
          find.text('Encerramento: 10/11/2026 – 10/12/2026'),
          findsOneWidget,
        );
        expect(queries.last.initialDepartureDate, DateTime(2026, 11, 10));
        expect(queries.last.finalDepartureDate, DateTime(2026, 12, 10));

        await tester.tap(
          find.bySemanticsIdentifier(
            'ordersList.activeFilter.departureDate.remove',
          ),
        );
        await _settle(tester);
        expect(queries.last.initialDepartureDate, isNull);
        expect(queries.last.finalDepartureDate, isNull);
        expect(find.textContaining('Encerramento:'), findsNothing);

        // Reaplica o intervalo e garante que "Limpar" também o remove.
        await _pumpPage(
          tester,
          _repo(items: _items(3), queries: queries),
          size: const Size(1000, 900),
          initialQuery: ServiceOrderQuery(
            status: const [StatusEnum.delivered, StatusEnum.disposed],
            initialDepartureDate: DateTime(2026, 11, 10),
            finalDepartureDate: DateTime(2026, 12, 10),
            size: 12,
          ),
        );
        await tester.tap(
          find.bySemanticsIdentifier('ordersList.strip.clearAll'),
        );
        await _settle(tester);
        expect(queries.last.initialDepartureDate, isNull);
        expect(queries.last.finalDepartureDate, isNull);
      },
    );
  });

  group('erro ao carregar a lista', () {
    for (final width in const [411.0, 1400.0]) {
      testWidgets(
        'falha na primeira carga em ${width.toInt()} px mostra erro, pede só a página 0 e tenta de novo',
        (tester) async {
          final handle = tester.ensureSemantics();
          final queries = <ServiceOrderQuery>[];
          var failing = true;
          await _pumpPage(
            tester,
            _repo(
              queries: queries,
              handler: (query) async {
                if (failing) return const Err(NetworkFailure());
                return Ok(
                  buildPage(_items(3), size: 12, totalElements: 3, last: true),
                );
              },
            ),
            size: Size(width, 891),
          );
          await _settle(tester);

          expect(queries.map((q) => q.page), [0]);
          expect(
            find.text('Não foi possível carregar as ordens de serviço.'),
            findsOneWidget,
          );
          expect(
            find.text('Verifique a conexão e tente novamente.'),
            findsOneWidget,
          );
          expect(
            find.text('Nenhuma ordem de serviço encontrada'),
            findsNothing,
          );
          expect(find.text('0 OS'), findsNothing);
          expect(find.textContaining('Nenhuma OS encontrada'), findsNothing);
          expect(find.byType(WsSortPills<ServiceOrderSortField>), findsNothing);
          expect(
            find.bySemanticsIdentifier('ordersList.search'),
            findsOneWidget,
          );
          expect(
            find.bySemanticsIdentifier('ordersList.quick.onlyOpen'),
            findsOneWidget,
          );

          final retry = find.bySemanticsIdentifier('ordersList.retry');
          expect(retry, findsOneWidget);
          expect(tester.getSemantics(retry).flagsCollection.isButton, isTrue);

          failing = false;
          await tester.tap(retry);
          await _settle(tester);

          expect(queries.map((q) => q.page), [0, 0]);
          expect(
            find.text('Não foi possível carregar as ordens de serviço.'),
            findsNothing,
          );
          expect(
            find.bySemanticsIdentifier('ordersList.card.1'),
            findsOneWidget,
          );
          handle.dispose();
        },
      );
    }

    testWidgets(
      'cartão de erro sem estouro de layout em 360 px com fonte 1.3x',
      (tester) async {
        await _pumpPage(
          tester,
          _repo(handler: (_) async => const Err(NetworkFailure())),
          size: const Size(360, 800),
          textScaler: const TextScaler.linear(1.3),
        );
        await _settle(tester);

        expect(
          find.text('Não foi possível carregar as ordens de serviço.'),
          findsOneWidget,
        );
        expect(find.bySemanticsIdentifier('ordersList.retry'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
