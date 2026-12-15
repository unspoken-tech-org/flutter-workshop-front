import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_detail.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/duplicate_merge_page.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:flutter_workshop_front/widgets/service_order/ws_order_card.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fixtures/service_order_fixture.dart';
import '../../../support/widget_test_harness.dart';

const _detailRouteName = 'service_order_details';

void main() {
  group('DuplicateMergePage', () {
    testWidgets('renderiza o layout do Stitch com WsOrderCard da última OS', (
      tester,
    ) async {
      final groups = [
        _group(10, 'Maria Fernanda Silva', [
          _device(
            501,
            label: 'Sala',
            serial: 'SN-TV-998877',
            orderCount: 3,
            lastOrder: _order(
              id: 1001,
              serviceCents: 28000,
              feeCents: 5000,
              urgency: true,
            ),
          ),
          _device(
            504,
            label: 'Quarto',
            lastOrder: _order(
              id: 842,
              status: StatusEnum.delivered,
              departure: DateTime(2026, 3, 14, 17),
              problem: 'Atualização de firmware',
              serviceCents: 12000,
            ),
          ),
        ]),
        _group(12, 'Carlos Eduardo Lima', [
          _device(702, orderCount: 2, lastOrder: _order(id: 988)),
          _device(705, lastOrder: _order(id: 871)),
          _device(709, lastOrder: _order(id: 720)),
        ]),
      ];

      await _pumpPage(tester, groups: groups);

      expect(find.text('Unificação de Aparelhos Duplicados'), findsOneWidget);
      expect(
        find.text('0 de 2 grupos revisados nesta sessão · 2 pendentes'),
        findsOneWidget,
      );
      expect(find.text('Passagens sem sobreposição'), findsNWidgets(2));
      expect(find.text('AP-501'), findsOneWidget);
      expect(find.text('Sala'), findsOneWidget);
      expect(find.text('S/N: SN-TV-998877'), findsOneWidget);
      expect(find.text('+ 2 outra(s) OS neste aparelho'), findsOneWidget);
      expect(find.text('Destino'), findsNWidgets(2));
      // Grupo com 3 aparelhos: os dois não-destino vêm marcados por padrão.
      expect(find.text('Será absorvido'), findsNWidgets(3));
      expect(find.text('Absorver'), findsNWidgets(2));
      expect(find.text('OS-1001'), findsOneWidget);
      expect(find.text('OS-0842'), findsOneWidget);

      final orderCard = tester.widget<WsOrderCard>(
        find.byWidgetPredicate(
          (widget) => widget is WsOrderCard && widget.orderNumber == 1001,
        ),
      );
      expect(orderCard.showCustomer, isFalse);
      expect(orderCard.showDevice, isFalse);
      expect(orderCard.showChevron, isTrue);
      expect(orderCard.trailingValue, const Money.fromCents(33000));

      expect(
        find.byTooltip(
          'Reexibe itens pulados nesta sessão e recarrega a lista',
        ),
        findsOneWidget,
      );
      expect(
        find.byTooltip('Oculta apenas nesta sessão (volta ao recarregar)'),
        findsNWidgets(2),
      );
    });

    testWidgets('mostra N OS registrada(s) apenas quando não há última OS', (
      tester,
    ) async {
      final groups = [
        _group(10, 'Maria Fernanda Silva', [
          _device(501, orderCount: 0),
          _device(502, lastOrder: _order(id: 1001)),
        ]),
      ];

      await _pumpPage(tester, groups: groups);

      expect(find.text('0 OS registrada(s)'), findsOneWidget);
      expect(find.byType(WsOrderCard), findsOneWidget);
    });

    testWidgets(
      'trocar destino e marcar/desmarcar absorção monta o payload de hoje',
      (tester) async {
        int? capturedTarget;
        List<int>? capturedSources;
        final groups = [
          _group(12, 'Carlos Eduardo Lima', [
            _device(702, orderCount: 2, lastOrder: _order(id: 988)),
            _device(705, lastOrder: _order(id: 871)),
            _device(709, lastOrder: _order(id: 720)),
          ]),
        ];
        await _pumpPage(
          tester,
          groups: groups,
          onMerge: (targetId, input) async {
            capturedTarget = targetId;
            capturedSources = input.sourceIds;
            return Ok(buildCustomerDeviceDetail(id: targetId));
          },
        );

        expect(
          find.text(
            'Destino: AP-702 · 2 aparelho(s) selecionado(s) para absorver.',
          ),
          findsOneWidget,
        );

        // Desmarca AP-709: visual neutro, sem selo.
        await _tap(tester, 'duplicates.group.12-702_705_709.absorb.709');
        expect(
          find.text(
            'Destino: AP-702 · 1 aparelho(s) selecionado(s) para absorver.',
          ),
          findsOneWidget,
        );
        expect(find.text('Será absorvido'), findsNWidgets(1));

        // Desmarca AP-705: sem absorvidos, unificar fica desabilitado.
        await _tap(tester, 'duplicates.group.12-702_705_709.absorb.705');
        expect(
          find.text('Selecione ao menos 1 aparelho para absorver em AP-702.'),
          findsOneWidget,
        );
        final mergeButton = tester.widget<FilledButton>(
          find.descendant(
            of: find.bySemanticsIdentifier(
              'duplicates.group.12-702_705_709.merge',
            ),
            matching: find.byType(FilledButton),
          ),
        );
        expect(mergeButton.onPressed, isNull);

        // Marca AP-705 de volta e troca o destino para AP-709.
        await _tap(tester, 'duplicates.group.12-702_705_709.absorb.705');
        await _tap(tester, 'duplicates.group.12-702_705_709.target.709');
        expect(
          find.text(
            'Destino: AP-709 · 1 aparelho(s) selecionado(s) para absorver.',
          ),
          findsOneWidget,
        );

        await _tap(tester, 'duplicates.group.12-702_705_709.merge');
        expect(find.text('Confirmar unificação'), findsWidgets);
        expect(
          find.textContaining('para AP-709 e AP-705 será removido.'),
          findsOneWidget,
        );
        await _tap(tester, 'duplicates.dialog.12-702_705_709.confirm');

        expect(capturedTarget, 709);
        expect(capturedSources, [705]);
      },
    );

    testWidgets('troca o destino em grupo de dois aparelhos e unifica', (
      tester,
    ) async {
      int? capturedTarget;
      List<int>? capturedSources;
      final groups = [
        _group(10, 'Maria Fernanda Silva', [
          _device(501, lastOrder: _order(id: 1001)),
          _device(504, lastOrder: _order(id: 842)),
        ]),
      ];
      await _pumpPage(
        tester,
        groups: groups,
        onMerge: (targetId, input) async {
          capturedTarget = targetId;
          capturedSources = input.sourceIds;
          return Ok(buildCustomerDeviceDetail(id: targetId));
        },
      );

      await _tap(tester, 'duplicates.group.10-501_504.target.504');
      expect(
        find.text(
          'Destino: AP-504 · 1 aparelho(s) selecionado(s) para absorver.',
        ),
        findsOneWidget,
      );
      expect(find.text('Destino'), findsOneWidget);
      expect(find.text('Será absorvido'), findsOneWidget);

      await _tap(tester, 'duplicates.group.10-501_504.merge');
      expect(find.text('Confirmar unificação'), findsWidgets);
      expect(
        find.textContaining('para AP-504 e AP-501 será removido.'),
        findsOneWidget,
      );
      await _tap(tester, 'duplicates.dialog.10-501_504.confirm');

      expect(capturedTarget, 504);
      expect(capturedSources, [501]);

      // Grupo unificado fica visível no filtro "Unificados" com o selo.
      await _tap(tester, 'duplicates.filter.merged');
      expect(find.text('Unificado em AP-504'), findsOneWidget);
    });

    testWidgets('pular por agora e desfazer decisão', (tester) async {
      final groups = [
        _group(10, 'Maria Fernanda Silva', [
          _device(501, lastOrder: _order(id: 1001)),
          _device(504, lastOrder: _order(id: 842)),
        ]),
      ];
      await _pumpPage(tester, groups: groups);

      await _tap(tester, 'duplicates.group.10-501_504.skip');
      expect(
        find.text('1 de 1 grupos revisados nesta sessão · 0 pendentes'),
        findsOneWidget,
      );
      expect(find.text('Higienização concluída!'), findsOneWidget);
      expect(
        find.textContaining('(0 unificado(s) · 1 pulado(s) nesta sessão).'),
        findsOneWidget,
      );

      await _tap(tester, 'duplicates.filter.skipped');
      expect(find.text('Pulado nesta sessão'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('duplicates.group.10-501_504.undo'),
        findsOneWidget,
      );

      await _tap(tester, 'duplicates.group.10-501_504.undo');
      await _tap(tester, 'duplicates.filter.pending');
      expect(
        find.bySemanticsIdentifier('duplicates.group.10-501_504.skip'),
        findsOneWidget,
      );
    });

    testWidgets('erro ao unificar aparece dentro do card', (tester) async {
      final groups = [
        _group(10, 'Maria Fernanda Silva', [
          _device(501, lastOrder: _order(id: 1001)),
          _device(504, lastOrder: _order(id: 842)),
        ]),
      ];
      await _pumpPage(
        tester,
        groups: groups,
        onMerge: (_, _) async =>
            const Err<CustomerDeviceDetail>(NetworkFailure()),
      );

      await _tap(tester, 'duplicates.group.10-501_504.merge');
      await _tap(tester, 'duplicates.dialog.10-501_504.confirm');

      expect(
        find.text('Não foi possível unificar os aparelhos selecionados.'),
        findsOneWidget,
      );
      expect(find.text('Higienização concluída!'), findsNothing);
      expect(
        find.bySemanticsIdentifier('duplicates.group.10-501_504.merge'),
        findsOneWidget,
      );
    });

    testWidgets('fila vazia e filtro sem resultado', (tester) async {
      await _pumpPage(tester, groups: const []);
      expect(find.text('Higienização concluída!'), findsOneWidget);
      expect(
        find.textContaining('(0 unificado(s) · 0 pulado(s) nesta sessão).'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('duplicates.empty.viewAll'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('duplicates.empty.reload'),
        findsOneWidget,
      );

      final groups = [
        _group(10, 'Maria Fernanda Silva', [
          _device(501, lastOrder: _order(id: 1001)),
          _device(504, lastOrder: _order(id: 842)),
        ]),
        _group(11, 'João Pedro Pereira', [
          _device(601, lastOrder: _order(id: 950)),
          _device(602, lastOrder: _order(id: 610)),
        ]),
      ];
      await _pumpPage(tester, groups: groups);

      await _tap(tester, 'duplicates.filter.skipped');
      expect(
        find.text('Nenhum grupo encontrado para os filtros selecionados.'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('duplicates.empty.showAll'),
        findsOneWidget,
      );

      await _tap(tester, 'duplicates.empty.showAll');
      expect(find.text('AP-501'), findsOneWidget);
      expect(find.text('AP-601'), findsOneWidget);
    });

    testWidgets('busca sem resultado e limpar busca', (tester) async {
      final groups = [
        _group(10, 'Maria Fernanda Silva', [
          _device(501, label: 'Sala', lastOrder: _order(id: 1001)),
          _device(504, lastOrder: _order(id: 842)),
        ]),
      ];
      await _pumpPage(tester, groups: groups);

      await tester.enterText(
        find.bySemanticsIdentifier('duplicates.search'),
        'inexistente',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      expect(
        find.text('Nenhum grupo encontrado para os filtros selecionados.'),
        findsOneWidget,
      );

      await _tap(tester, 'duplicates.empty.showAll');
      expect(find.text('AP-501'), findsOneWidget);
      expect(find.text('inexistente'), findsNothing);
    });

    testWidgets('paginação local e carregar mais grupos', (tester) async {
      final groups = [
        for (var i = 0; i < 4; i++)
          _group(20 + i, 'Cliente ${i + 1}', [
            _device(900 + i * 2, customerId: 20 + i),
            _device(901 + i * 2, customerId: 20 + i),
          ]),
      ];
      final extra = _group(30, 'Cliente 5', [
        _device(950, customerId: 30),
        _device(951, customerId: 30),
      ]);
      final pagesRequested = <int>[];
      await _pumpPage(
        tester,
        groups: const [],
        onFind: (page, size) async {
          pagesRequested.add(page);
          if (page == 0) {
            return Ok(
              buildPage(
                groups,
                page: 0,
                size: size,
                totalElements: 5,
                last: false,
              ),
            );
          }
          return Ok(
            buildPage(
              [extra],
              page: 1,
              size: size,
              totalElements: 5,
              last: true,
            ),
          );
        },
      );

      expect(find.text('Página 1 de 2 · 4 grupo(s)'), findsOneWidget);
      expect(find.text('Cliente 1'), findsOneWidget);
      expect(find.text('Cliente 3'), findsOneWidget);
      expect(find.text('Cliente 4'), findsNothing);
      expect(find.bySemanticsIdentifier('duplicates.loadMore'), findsOneWidget);

      final previous = tester.widget<OutlinedButton>(
        find.descendant(
          of: find.bySemanticsIdentifier('duplicates.pagination.previous'),
          matching: find.byType(OutlinedButton),
        ),
      );
      expect(previous.onPressed, isNull);

      await _tap(tester, 'duplicates.pagination.next');
      expect(find.text('Página 2 de 2 · 4 grupo(s)'), findsOneWidget);
      expect(find.text('Cliente 4'), findsOneWidget);
      expect(find.text('Cliente 1'), findsNothing);

      await _tap(tester, 'duplicates.loadMore');
      expect(pagesRequested, [0, 1]);
      expect(find.text('Cliente 5'), findsOneWidget);
      expect(find.bySemanticsIdentifier('duplicates.loadMore'), findsNothing);
    });

    testWidgets('falha de carga inicial mostra erro com tentar novamente', (
      tester,
    ) async {
      var fail = true;
      final groups = [
        _group(10, 'Maria Fernanda Silva', [
          _device(501, lastOrder: _order(id: 1001)),
          _device(504, lastOrder: _order(id: 842)),
        ]),
      ];
      final repo = FakeCustomerDeviceRepository();
      repo.onFindDuplicateCandidates = (page, size) async {
        if (fail) {
          return const Err<Page<DuplicateCandidateGroup>>(NetworkFailure());
        }
        return Ok(buildPage(groups, size: size, totalElements: groups.length));
      };
      await _pumpPage(tester, repo: repo);

      expect(
        find.text('Não foi possível carregar os candidatos a duplicado.'),
        findsOneWidget,
      );
      expect(find.text('Higienização concluída!'), findsNothing);
      expect(
        find.bySemanticsIdentifier('duplicates.error.retry'),
        findsOneWidget,
      );

      fail = false;
      await _tap(tester, 'duplicates.error.retry');
      expect(find.text('AP-501'), findsOneWidget);
    });

    testWidgets('mantém busca e seleção ao cruzar o breakpoint', (
      tester,
    ) async {
      final groups = [
        _group(12, 'Carlos Eduardo Lima', [
          _device(702, orderCount: 2, lastOrder: _order(id: 988)),
          _device(705, lastOrder: _order(id: 871)),
          _device(709, lastOrder: _order(id: 720)),
        ]),
      ];
      await _pumpPage(tester, groups: groups);

      await tester.enterText(
        find.bySemanticsIdentifier('duplicates.search'),
        'Carlos',
      );
      await _tap(tester, 'duplicates.group.12-702_705_709.absorb.709');
      expect(find.text('Carlos'), findsOneWidget);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();

      expect(find.text('Carlos'), findsOneWidget);
      expect(
        find.text(
          'Destino: AP-702 · 1 aparelho(s) selecionado(s) para absorver.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('tocar no card da OS abre a OS e não muda a seleção', (
      tester,
    ) async {
      final groups = [
        _group(12, 'Carlos Eduardo Lima', [
          _device(702, orderCount: 2, lastOrder: _order(id: 988)),
          _device(705, lastOrder: _order(id: 871)),
          _device(709, lastOrder: _order(id: 720)),
        ]),
      ];
      await _pumpPage(tester, groups: groups);

      expect(
        find.text(
          'Destino: AP-702 · 2 aparelho(s) selecionado(s) para absorver.',
        ),
        findsOneWidget,
      );

      await _tap(tester, 'duplicates.order.871');
      expect(find.text('Detalhes da OS 871'), findsOneWidget);

      Navigator.of(tester.element(find.text('Detalhes da OS 871'))).pop();
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Destino: AP-702 · 2 aparelho(s) selecionado(s) para absorver.',
        ),
        findsOneWidget,
      );
      expect(find.text('Destino'), findsOneWidget);
    });

    testWidgets('sem overflow em 1280 e 390 com textos longos', (tester) async {
      const longName = 'Maria Fernanda de Albuquerque Silva Pereira dos Santos';
      const longProblem =
          'Não liga após queda de energia e apresenta ruído metálico constante';
      final groups = [
        _group(10, longName, [
          _device(
            501,
            label: 'Sala de estar principal da casa de praia',
            serial: 'SN-TV-998877-ABCDEFGHIJKLMNOPQRSTUVWXYZ',
            orderCount: 12,
            lastOrder: _order(
              id: 1001,
              problem: longProblem,
              serviceCents: 123456789,
              feeCents: 98765,
              urgency: true,
              revision: true,
            ),
          ),
          _device(
            504,
            label: 'Quarto',
            orderCount: 2,
            lastOrder: _order(
              id: 842,
              status: StatusEnum.waitingApproval,
              departure: DateTime(2026, 3, 14, 17),
              problem: longProblem,
              serviceCents: 12000,
            ),
          ),
          _device(
            709,
            lastOrder: _order(
              id: 720,
              status: StatusEnum.delivered,
              departure: DateTime(2026, 3, 23, 17, 45),
              problem: longProblem,
            ),
          ),
        ]),
      ];

      for (final size in const [Size(1280, 900), Size(390, 844)]) {
        await _pumpPage(tester, groups: groups, size: size);
        expect(tester.takeException(), isNull, reason: 'overflow em $size');
        expect(find.text('AP-501'), findsOneWidget);
      }
    });
  });
  group('DuplicateMergePage mobile 390px (WORKS-146)', () {
    const mobileSize = Size(390, 844);

    List<DuplicateCandidateGroup> groups() => [
      _group(10, 'Maria Fernanda Silva', [
        _device(
          501,
          label: 'Sala',
          serial: 'SN-TV-998877',
          orderCount: 3,
          lastOrder: _order(
            id: 1001,
            serviceCents: 28000,
            feeCents: 5000,
            urgency: true,
          ),
        ),
        _device(
          504,
          label: 'Quarto',
          lastOrder: _order(
            id: 842,
            status: StatusEnum.delivered,
            departure: DateTime(2026, 3, 14, 17),
            problem: 'Atualização de firmware',
            serviceCents: 12000,
          ),
        ),
      ]),
      _group(12, 'Carlos Eduardo Lima', [
        _device(702, orderCount: 2, lastOrder: _order(id: 988)),
        _device(705, lastOrder: _order(id: 871)),
        _device(709, lastOrder: _order(id: 720)),
      ]),
    ];

    testWidgets(
      'layout compacto empilha candidatos em 1 coluna e usa WsOrderCard compacto',
      (tester) async {
        await _pumpPage(
          tester,
          groups: groups(),
          size: mobileSize,
          textScaler: const TextScaler.linear(1),
        );

        // O título fica só na AppBar, com o recarregar ao lado.
        expect(find.text('Unificação de Aparelhos Duplicados'), findsNothing);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.bySemanticsIdentifier('duplicates.reloadHeader'),
          ),
          findsOneWidget,
        );
        expect(
          find.byTooltip(
            'Reexibe itens pulados nesta sessão e recarrega a lista',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Ferramenta temporária · Higienização'),
          findsOneWidget,
        );
        expect(
          find.text('0 de 2 grupos revisados nesta sessão · 2 pendentes'),
          findsOneWidget,
        );
        expect(find.textContaining('Garantia de integridade:'), findsOneWidget);

        final searchRect = tester.getRect(
          find.bySemanticsIdentifier('duplicates.search'),
        );
        expect(searchRect.width, greaterThan(280));
        expect(
          find.text('Filtrar por cliente, aparelho, modelo ou AP-XXXX'),
          findsOneWidget,
        );
        for (final id in [
          'duplicates.filter.pending',
          'duplicates.filter.skipped',
          'duplicates.filter.merged',
          'duplicates.filter.all',
        ]) {
          expect(find.bySemanticsIdentifier(id), findsOneWidget);
        }

        final firstOrderRect = tester.getRect(
          find.bySemanticsIdentifier('duplicates.order.1001'),
        );
        final secondOrderRect = tester.getRect(
          find.bySemanticsIdentifier('duplicates.order.842'),
        );
        expect(secondOrderRect.top, greaterThan(firstOrderRect.bottom));
        expect(secondOrderRect.left, firstOrderRect.left);
        expect(firstOrderRect.width, greaterThan(260));

        expect(find.byIcon(Symbols.label), findsWidgets);
        expect(find.byIcon(Symbols.qr_code), findsWidgets);
        expect(find.text('Sala'), findsOneWidget);
        expect(find.text('S/N: SN-TV-998877'), findsOneWidget);

        final orderCard = tester.widget<WsOrderCard>(
          find.byWidgetPredicate(
            (widget) => widget is WsOrderCard && widget.orderNumber == 1001,
          ),
        );
        expect(orderCard.compact, isTrue);
        expect(orderCard.showCustomer, isFalse);
        expect(orderCard.showDevice, isFalse);
        expect(orderCard.showChevron, isTrue);
        expect(orderCard.trailingValue, const Money.fromCents(33000));

        expect(
          find.bySemanticsIdentifier(
            'duplicates.group.12-702_705_709.absorb.709',
          ),
          findsOneWidget,
        );
        expect(find.text('Absorver'), findsNWidgets(2));

        final mergeRect = tester.getRect(
          find.bySemanticsIdentifier('duplicates.group.10-501_504.merge'),
        );
        expect(mergeRect.width, greaterThan(300));
        expect(mergeRect.height, greaterThanOrEqualTo(44));
        final skipRect = tester.getRect(
          find.bySemanticsIdentifier('duplicates.group.10-501_504.skip'),
        );
        expect(skipRect.width, greaterThan(300));
        expect(skipRect.height, greaterThanOrEqualTo(44));
        expect(
          find.byTooltip('Oculta apenas nesta sessão (volta ao recarregar)'),
          findsNWidgets(2),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('unificar mostra estado unificado e desfazer decisão', (
      tester,
    ) async {
      final singleGroup = groups().take(1).toList();
      await _pumpPage(
        tester,
        groups: singleGroup,
        size: mobileSize,
        textScaler: const TextScaler.linear(1),
        onMerge: (targetId, _) async =>
            Ok(buildCustomerDeviceDetail(id: targetId)),
      );

      await _tap(tester, 'duplicates.group.10-501_504.merge');
      expect(find.text('Confirmar unificação'), findsWidgets);
      await _tap(tester, 'duplicates.dialog.10-501_504.confirm');
      await _tap(tester, 'duplicates.filter.merged');

      expect(find.text('Unificado em AP-501'), findsOneWidget);
      expect(find.text('Destino'), findsOneWidget);
      expect(find.text('Absorvido'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('duplicates.group.10-501_504.undo'),
        findsOneWidget,
      );
      final undoRect = tester.getRect(
        find.bySemanticsIdentifier('duplicates.group.10-501_504.undo'),
      );
      expect(undoRect.width, greaterThan(300));
      expect(undoRect.height, greaterThanOrEqualTo(44));

      await _tap(tester, 'duplicates.group.10-501_504.undo');
      await _tap(tester, 'duplicates.filter.pending');
      expect(
        find.bySemanticsIdentifier('duplicates.group.10-501_504.merge'),
        findsOneWidget,
      );
      expect(find.text('Unificado em AP-501'), findsNothing);
    });

    testWidgets('grupo pulado mostra selo e desfazer decisão', (tester) async {
      final singleGroup = groups().take(1).toList();
      await _pumpPage(
        tester,
        groups: singleGroup,
        size: mobileSize,
        textScaler: const TextScaler.linear(1),
      );

      await _tap(tester, 'duplicates.group.10-501_504.skip');
      await _tap(tester, 'duplicates.filter.skipped');
      expect(find.text('Pulado nesta sessão'), findsOneWidget);
      expect(find.text('Desfazer decisão'), findsOneWidget);
      expect(find.text('3 OS'), findsOneWidget);
      expect(find.text('1 OS'), findsOneWidget);

      await _tap(tester, 'duplicates.group.10-501_504.undo');
      await _tap(tester, 'duplicates.filter.pending');
      expect(
        find.bySemanticsIdentifier('duplicates.group.10-501_504.skip'),
        findsOneWidget,
      );
    });

    testWidgets('erro ao unificar aparece dentro do card em mobile', (
      tester,
    ) async {
      final singleGroup = groups().take(1).toList();
      await _pumpPage(
        tester,
        groups: singleGroup,
        size: mobileSize,
        textScaler: const TextScaler.linear(1),
        onMerge: (_, _) async =>
            const Err<CustomerDeviceDetail>(NetworkFailure()),
      );

      await _tap(tester, 'duplicates.group.10-501_504.merge');
      await _tap(tester, 'duplicates.dialog.10-501_504.confirm');

      expect(
        find.text('Não foi possível unificar os aparelhos selecionados.'),
        findsOneWidget,
      );
      expect(find.text('Higienização concluída!'), findsNothing);
      expect(
        find.bySemanticsIdentifier('duplicates.group.10-501_504.merge'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('fila vazia e filtro sem resultado em mobile', (tester) async {
      await _pumpPage(
        tester,
        groups: const [],
        size: mobileSize,
        textScaler: const TextScaler.linear(1),
      );
      expect(find.text('Higienização concluída!'), findsOneWidget);
      expect(
        find.textContaining('(0 unificado(s) · 0 pulado(s) nesta sessão).'),
        findsOneWidget,
      );
      final reloadWidth = tester
          .getRect(find.bySemanticsIdentifier('duplicates.empty.reload'))
          .width;
      expect(reloadWidth, greaterThan(300));

      await _pumpPage(
        tester,
        groups: groups().take(1).toList(),
        size: mobileSize,
        textScaler: const TextScaler.linear(1),
      );
      await _tap(tester, 'duplicates.filter.skipped');
      expect(
        find.text('Nenhum grupo encontrado para os filtros selecionados.'),
        findsOneWidget,
      );
      await _tap(tester, 'duplicates.empty.showAll');
      expect(find.text('AP-501'), findsOneWidget);
    });

    testWidgets('erro de carga inicial e de carregar mais com retry', (
      tester,
    ) async {
      var failInitial = true;
      final initialRepo = FakeCustomerDeviceRepository()
        ..onFindDuplicateCandidates = (page, size) async {
          if (failInitial) {
            return const Err<Page<DuplicateCandidateGroup>>(NetworkFailure());
          }
          final loaded = groups();
          return Ok(
            buildPage(
              loaded,
              page: page,
              size: size,
              totalElements: loaded.length,
              last: true,
            ),
          );
        };
      await _pumpPage(
        tester,
        repo: initialRepo,
        size: mobileSize,
        textScaler: const TextScaler.linear(1),
      );
      expect(
        find.text('Não foi possível carregar os candidatos a duplicado.'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('duplicates.error.retry'),
        findsOneWidget,
      );
      failInitial = false;
      await _tap(tester, 'duplicates.error.retry');
      expect(find.text('AP-501'), findsOneWidget);

      var failMore = true;
      final pageGroups = groups();
      final extra = _group(99, 'Cliente Extra', [
        _device(950, customerId: 99),
        _device(951, customerId: 99),
      ]);
      final loadMoreRepo = FakeCustomerDeviceRepository()
        ..onFindDuplicateCandidates = (page, size) async {
          if (page == 0) {
            return Ok(
              buildPage(
                pageGroups,
                page: 0,
                size: size,
                totalElements: 3,
                last: false,
              ),
            );
          }
          if (failMore) {
            return const Err<Page<DuplicateCandidateGroup>>(NetworkFailure());
          }
          return Ok(
            buildPage(
              [extra],
              page: 1,
              size: size,
              totalElements: 3,
              last: true,
            ),
          );
        };
      await _pumpPage(
        tester,
        repo: loadMoreRepo,
        size: mobileSize,
        textScaler: const TextScaler.linear(1),
      );
      await _tap(tester, 'duplicates.loadMore');
      expect(
        find.text('Não foi possível carregar mais grupos.'),
        findsOneWidget,
      );
      expect(find.bySemanticsIdentifier('duplicates.loadMore'), findsOneWidget);
      failMore = false;
      await _tap(tester, 'duplicates.loadMore');
      expect(find.text('Cliente Extra'), findsOneWidget);
      expect(find.bySemanticsIdentifier('duplicates.loadMore'), findsNothing);
    });

    testWidgets('paginação e carregar mais ocupam a largura total', (
      tester,
    ) async {
      final pageGroups = [
        ...groups(),
        _group(30, 'Cliente Três', [
          _device(930, customerId: 30),
          _device(931, customerId: 30),
        ]),
        _group(31, 'Cliente Quatro', [
          _device(940, customerId: 31),
          _device(941, customerId: 31),
        ]),
      ];
      final repo = FakeCustomerDeviceRepository()
        ..onFindDuplicateCandidates = (page, size) async => Ok(
          buildPage(
            pageGroups,
            page: page,
            size: size,
            totalElements: 4,
            last: false,
          ),
        );
      await _pumpPage(
        tester,
        repo: repo,
        size: mobileSize,
        textScaler: const TextScaler.linear(1),
      );

      expect(find.text('Página 1 de 2 · 4 grupo(s)'), findsOneWidget);
      final previousRect = tester.getRect(
        find.bySemanticsIdentifier('duplicates.pagination.previous'),
      );
      final nextRect = tester.getRect(
        find.bySemanticsIdentifier('duplicates.pagination.next'),
      );
      expect(previousRect.top, nextRect.top);
      expect(previousRect.height, greaterThanOrEqualTo(44));
      expect(nextRect.height, greaterThanOrEqualTo(44));
      expect(nextRect.left, greaterThan(previousRect.right));

      final loadMoreRect = tester.getRect(
        find.bySemanticsIdentifier('duplicates.loadMore'),
      );
      expect(loadMoreRect.width, greaterThan(300));
      expect(loadMoreRect.height, greaterThanOrEqualTo(44));

      await _tap(tester, 'duplicates.pagination.next');
      expect(find.text('Página 2 de 2 · 4 grupo(s)'), findsOneWidget);
    });

    testWidgets(
      'teclado viewInsets 300 e fonte 1.3x com textos longos sem overflow',
      (tester) async {
        final longGroup = [
          _group(10, 'Maria Fernanda de Albuquerque Silva Pereira dos Santos', [
            _device(
              501,
              label: 'Sala de estar principal da casa de praia',
              serial: 'SN-TV-998877-ABCDEFGHIJKLMNOPQRSTUVWXYZ',
              orderCount: 12,
              lastOrder: _order(
                id: 1001,
                problem:
                    'Não liga após queda de energia e apresenta ruído metálico constante',
                serviceCents: 28000,
                feeCents: 5000,
                urgency: true,
                revision: true,
              ),
            ),
            _device(
              504,
              label: 'Quarto',
              orderCount: 2,
              lastOrder: _order(
                id: 842,
                status: StatusEnum.waitingApproval,
                departure: DateTime(2026, 3, 14, 17),
                problem:
                    'Não liga após queda de energia e apresenta ruído metálico constante',
                serviceCents: 12000,
              ),
            ),
          ]),
        ];
        await _pumpPage(
          tester,
          groups: longGroup,
          size: mobileSize,
          textScaler: const TextScaler.linear(1.3),
          keyboardInset: 300,
        );

        final searchFinder = find.bySemanticsIdentifier('duplicates.search');
        await tester.ensureVisible(searchFinder);
        await tester.pump();
        await tester.tap(searchFinder);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(
          find.bySemanticsIdentifier('duplicates.reloadHeader'),
          findsOneWidget,
        );
        expect(find.text('AP-501'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('duplicates.group.10-501_504.merge'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}

CustomerDeviceOrderSummary _order({
  int id = 1001,
  StatusEnum status = StatusEnum.ready,
  DateTime? entry,
  DateTime? departure,
  String problem = 'Não liga após queda de energia',
  int serviceCents = 28000,
  int feeCents = 0,
  bool urgency = false,
  bool revision = false,
}) {
  return CustomerDeviceOrderSummary(
    id: id,
    status: status,
    entryDate: entry ?? DateTime(2026, 11, 20),
    departureDate: departure,
    closedAt: departure,
    problem: problem,
    budgetFee: Money.fromCents(feeCents),
    serviceValue: Money.fromCents(serviceCents),
    revision: revision,
    urgency: urgency,
  );
}

CustomerDeviceSummary _device(
  int id, {
  int customerId = 10,
  String? label,
  String? serial,
  int orderCount = 1,
  CustomerDeviceOrderSummary? lastOrder,
}) {
  return buildCustomerDeviceSummary(
    id: id,
    customerId: customerId,
    typeId: 1,
    typeName: 'Televisor',
    brandId: 1,
    brandName: 'Samsung',
    modelId: 1,
    modelName: 'UN50AU7700',
    colors: const [CustomerDeviceColor(id: 1, name: 'Preto')],
    label: label,
    serialNumber: serial,
    orderCount: orderCount,
    lastOrder: lastOrder,
    duplicateCandidateIds: const [],
  );
}

DuplicateCandidateGroup _group(
  int customerId,
  String customerName,
  List<CustomerDeviceSummary> devices,
) {
  return DuplicateCandidateGroup(
    customerId: customerId,
    customerName: customerName,
    typeName: 'Televisor',
    brandName: 'Samsung',
    modelName: 'UN50AU7700',
    colors: const [CustomerDeviceColor(id: 1, name: 'Preto')],
    devices: devices,
  );
}

Future<void> _pumpPage(
  WidgetTester tester, {
  List<DuplicateCandidateGroup> groups = const [],
  FakeCustomerDeviceRepository? repo,
  Future<Result<CustomerDeviceDetail>> Function(
    int targetId,
    MergeCustomerDevicesInput input,
  )?
  onMerge,
  Future<Result<Page<DuplicateCandidateGroup>>> Function(int page, int size)?
  onFind,
  Size size = const Size(1280, 900),
  TextScaler? textScaler,
  double keyboardInset = 0,
}) async {
  final deviceRepo = repo ?? FakeCustomerDeviceRepository();
  if (repo == null) {
    deviceRepo.onFindDuplicateCandidates =
        onFind ??
        (page, size) async => Ok(
          buildPage(
            groups,
            page: page,
            size: size,
            totalElements: groups.length,
            last: true,
          ),
        );
    if (onMerge != null) {
      deviceRepo.onMerge = onMerge;
    }
  }

  configureDesktopTestViewport(tester, size: size);
  if (keyboardInset > 0) {
    tester.view.viewInsets = FakeViewPadding(bottom: keyboardInset);
  }
  addTearDown(tester.view.resetViewInsets);
  final router = GoRouter(
    initialLocation: '/customer-devices/duplicates',
    routes: [
      GoRoute(
        path: '/customer-devices/duplicates',
        name: DuplicateMergePage.route,
        builder: (_, _) => const DuplicateMergePage(),
      ),
      GoRoute(
        path: '/service-orders/:id',
        name: _detailRouteName,
        builder: (_, state) => Scaffold(
          body: Text('Detalhes da OS ${state.pathParameters['id']}'),
        ),
      ),
    ],
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<CustomerDeviceRepository>.value(value: deviceRepo),
        ChangeNotifierProvider(create: (_) => WsDrawerController()),
      ],
      child: MaterialApp.router(
        theme: WsTheme.light(disablePageTransitions: true),
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String semanticsId) async {
  final finder = find.bySemanticsIdentifier(semanticsId);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
