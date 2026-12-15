import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/route/ws_route_observer.dart';
import 'package:flutter_workshop_front/models/customer/customer_model.dart';
import 'package:flutter_workshop_front/models/customer/input_customer.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_detail_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_detail_shimmer.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import '../../../support/fakes/fake_customer_repository.dart';
import '../../../support/fakes/fake_service_order_repositories.dart';
import '../../../support/fixtures/customer_fixture.dart';
import '../../../support/fixtures/service_order_fixture.dart';
import '../../../support/widget_test_harness.dart';

void main() {
  testWidgets(
    'volta de outra rota recarrega cliente e aparelhos sem esconder o conteúdo',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1440, 1080));

      var devices = <CustomerDeviceSummary>[
        buildCustomerDeviceSummary(id: 501),
      ];
      var listCalls = 0;
      Completer<Result<List<CustomerDeviceSummary>>>? nextList;

      final customerRepo = FakeCustomerRepository()
        ..onGetCustomer = (customerId) async =>
            Ok(makeCustomerModel(customerId: customerId));
      final deviceRepo = FakeCustomerDeviceRepository()
        ..onListByCustomer = (_) async {
          listCalls++;
          final pending = nextList;
          if (pending != null) {
            nextList = null;
            return pending.future;
          }
          return Ok(devices);
        };

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CustomerRepository>.value(value: customerRepo),
            Provider<CustomerDeviceRepository>.value(value: deviceRepo),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: MaterialApp(
            navigatorObservers: [wsRouteObserver],
            home: const CustomerDetailPage(customerId: 10),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(customerRepo.getCalls, 1);
      expect(listCalls, 1);
      expect(find.text('AP-501'), findsOneWidget);
      expect(find.text('Sem imagem'), findsNothing);

      // Enquanto a tela está fora, o cliente ganha um aparelho e uma OS.
      final gate = Completer<Result<List<CustomerDeviceSummary>>>();
      nextList = gate;
      devices = [
        buildCustomerDeviceSummary(
          id: 501,
          lastOrder: CustomerDeviceOrderSummary(
            id: 1001,
            status: StatusEnum.ready,
            entryDate: DateTime(2026, 12, 4, 10),
            problem: 'Sem imagem',
            budgetFee: const Money.fromCents(5000),
            serviceValue: const Money.fromCents(15000),
            revision: false,
            urgency: false,
          ),
        ),
        buildCustomerDeviceSummary(id: 502),
      ];

      final state = tester.state<State<CustomerDetailPage>>(
        find.byType(CustomerDetailPage),
      );
      unawaited(
        Navigator.of(state.context).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('outra tela')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('outra tela'), findsOneWidget);

      Navigator.of(state.context).pop();
      await tester.pump();

      // A recarga está em andamento, mas o conteúdo anterior continua na tela.
      expect(find.text('AP-501'), findsOneWidget);
      expect(find.byType(CustomerDetailShimmer), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Sem imagem'), findsNothing);

      gate.complete(Ok(devices));
      await tester.pumpAndSettle();

      expect(customerRepo.getCalls, 2);
      expect(listCalls, 2);
      expect(find.text('AP-501'), findsOneWidget);
      expect(find.text('AP-502'), findsOneWidget);
      expect(find.text('Sem imagem'), findsOneWidget);
    },
  );

  group('mobile 390px', () {
    Future<void> pumpMobileDetail(
      WidgetTester tester, {
      required FakeCustomerRepository customerRepository,
      required FakeCustomerDeviceRepository deviceRepository,
      TextScaler textScaler = const TextScaler.linear(1.3),
    }) async {
      configureDesktopTestViewport(tester, size: const Size(390, 844));
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<CustomerRepository>.value(value: customerRepository),
            Provider<CustomerDeviceRepository>.value(value: deviceRepository),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: MaterialApp(
            theme: WsTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
            home: const CustomerDetailPage(customerId: 10),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    FakeCustomerRepository customerRepository({String? cpf, String? gender}) {
      return FakeCustomerRepository()
        ..onGetCustomer = (customerId) async => Ok(
          makeCustomerModel(
            customerId: customerId,
            name: 'Maria Fernanda Silva',
            cpf: cpf ?? '52998224725',
            gender: gender ?? 'F',
            email: 'maria.fernanda@email.com',
            notes: 'Prefere contato via WhatsApp no período da tarde.',
            phones: [
              PhoneModel(
                idCellphone: 1,
                number: '11999990000',
                main: true,
                name: 'Principal',
              ),
              PhoneModel(
                idCellphone: 2,
                number: '11988881111',
                main: false,
                name: 'Esposa',
              ),
            ],
          ),
        );
    }

    FakeCustomerDeviceRepository devicesRepository({
      List<CustomerDeviceSummary>? devices,
      List<CustomerDeviceOrderSummary> orders = const [],
    }) {
      final repo = FakeCustomerDeviceRepository()
        ..onListByCustomer = (_) async =>
            Ok(devices ?? [buildCustomerDeviceSummary(id: 501)]);
      repo.onGetById = (id) async =>
          Ok(buildCustomerDeviceDetail(id: id, orders: orders));
      return repo;
    }

    testWidgets(
      'histórico expandido mantém Última OS, ícones de Urgente/Revisão, '
      '"Na oficina" em warning e datas em mono',
      (tester) async {
        final orders = [
          CustomerDeviceOrderSummary(
            id: 1001,
            status: StatusEnum.ready,
            entryDate: DateTime(2026, 11, 20),
            problem: 'Não liga após queda de energia',
            budgetFee: const Money.fromCents(5000),
            serviceValue: const Money.fromCents(30000),
            revision: false,
            urgency: true,
          ),
          CustomerDeviceOrderSummary(
            id: 912,
            status: StatusEnum.delivered,
            entryDate: DateTime(2026, 8, 12, 9),
            departureDate: DateTime(2026, 8, 14, 17),
            problem: 'Troca de barra de LED',
            budgetFee: Money.zero,
            serviceValue: const Money.fromCents(42000),
            revision: true,
            urgency: false,
            inWarranty: true,
            warrantyDays: 90,
          ),
        ];
        final deviceRepo = devicesRepository(
          devices: [
            buildCustomerDeviceSummary(
              id: 501,
              code: 'AP-501',
              customerId: 10,
              label: 'Sala',
              serialNumber: 'SN-TV-998877',
              physicalNotes: 'Pequeno risco na moldura inferior direita.',
              orderCount: 2,
              hasOpenOrder: true,
              openOrderId: 1001,
              warrantyUntil: DateTime(2027, 2, 22),
              inWarranty: true,
              lastOrder: orders.first,
            ),
          ],
          orders: orders,
        );

        await pumpMobileDetail(
          tester,
          customerRepository: customerRepository(),
          deviceRepository: deviceRepo,
        );

        expect(find.text('Última OS'), findsOneWidget);
        expect(find.text('Urgente'), findsNothing);
        expect(find.text('Revisão'), findsNothing);
        expect(find.byTooltip('Urgente'), findsOneWidget);
        expect(find.byIcon(Symbols.hourglass_top), findsOneWidget);

        final openOrderText = tester.widget<Text>(
          find.text('Na oficina (OS-1001)'),
        );
        expect(openOrderText.style?.color, WsColors.warning);

        final entryText = tester.widget<Text>(
          find.textContaining('Entrada: 20/11 00:00'),
        );
        expect(entryText.style?.fontFamily, WsFonts.mono);

        final toggle = find.bySemanticsIdentifier(
          'customerDetail.device.AP-501.toggleExpand',
        );
        await tester.ensureVisible(toggle);
        await tester.tap(toggle);
        await tester.pumpAndSettle();

        expect(find.text('Histórico completo de OS (2)'), findsOneWidget);
        expect(find.text('Última OS'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('customerDetail.orderItem.1001'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('customerDetail.orderItem.912'),
          findsOneWidget,
        );
        expect(find.text('Revisão'), findsNothing);
        expect(find.byTooltip('Em revisão'), findsOneWidget);
        expect(find.byIcon(Symbols.hourglass_top), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'edição fica inline no card, sem modal, com rodapé Cancelar/Salvar',
      (tester) async {
        InputCustomer? saved;
        final repo = customerRepository();
        repo.onUpdateCustomer = (customerId, input) async {
          saved = input;
          return Ok(
            makeCustomerModel(
              customerId: customerId,
              name: input.name ?? 'Maria Fernanda Silva',
              cpf: input.cpf ?? '52998224725',
              gender: input.gender ?? 'F',
              email: input.email,
              notes: input.notes,
              phones: const [],
            ),
          );
        };
        final deviceRepo = devicesRepository();

        await pumpMobileDetail(
          tester,
          customerRepository: repo,
          deviceRepository: deviceRepo,
        );

        expect(
          find.bySemanticsIdentifier('customerDetail.newOrderButton'),
          findsOneWidget,
        );
        await tester.tap(
          find.bySemanticsIdentifier('customerDetail.editCustomer'),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Dialog), findsNothing);
        expect(find.text('Editar cliente'), findsOneWidget);
        expect(
          find.bySemanticsIdentifier('customerDetail.editName'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('customerDetail.cancelEditCustomer'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('customerDetail.saveEditCustomer'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('customerDetail.newOrderButton'),
          findsNothing,
        );

        await tester.enterText(
          find.bySemanticsIdentifier('customerDetail.editName'),
          'Maria Atualizada',
        );
        await tester.tap(
          find.bySemanticsIdentifier('customerDetail.saveEditCustomer'),
        );
        await tester.pumpAndSettle();

        expect(saved?.name, 'Maria Atualizada');
        expect(repo.updateCalls, 1);
        expect(find.text('Maria Atualizada'), findsOneWidget);
        expect(find.text('Editar cliente'), findsNothing);
        expect(
          find.bySemanticsIdentifier('customerDetail.newOrderButton'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'carregando mostra o shimmer em 1 coluna; depois o nome fica só na AppBar',
      (tester) async {
        final pending = Completer<Result<CustomerModel>>();
        final repo = FakeCustomerRepository()
          ..onGetCustomer = (_) => pending.future;
        configureDesktopTestViewport(tester, size: const Size(390, 844));
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<CustomerRepository>.value(value: repo),
              Provider<CustomerDeviceRepository>.value(
                value: devicesRepository(devices: const []),
              ),
              ChangeNotifierProvider(create: (_) => WsDrawerController()),
            ],
            child: const MaterialApp(home: CustomerDetailPage(customerId: 10)),
          ),
        );
        await tester.pump();

        expect(
          tester
              .widget<CustomerDetailShimmer>(find.byType(CustomerDetailShimmer))
              .singleColumn,
          isTrue,
        );
        expect(find.text('Ficha do Cliente'), findsOneWidget);

        final customer = makeCustomerModel(customerId: 10);
        pending.complete(Ok(customer));
        await tester.pumpAndSettle();

        expect(find.text(customer.name), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(customer.name),
          ),
          findsOneWidget,
        );
        expect(find.text('Ficha do Cliente'), findsNothing);
      },
    );

    testWidgets(
      'CNPJ mostra Sexo "—", estado sem aparelhos e zero overflow em 1.3x',
      (tester) async {
        final repo = customerRepository(cpf: '11222333000181', gender: '');
        final deviceRepo = devicesRepository(devices: const []);

        await pumpMobileDetail(
          tester,
          customerRepository: repo,
          deviceRepository: deviceRepo,
        );

        expect(find.text('CNPJ'), findsOneWidget);
        expect(find.text('Sexo'), findsOneWidget);
        expect(
          find.descendant(
            of: find.bySemanticsIdentifier('customerDetail.gender'),
            matching: find.text('—'),
          ),
          findsOneWidget,
        );
        expect(find.text('Não se aplica a CNPJ'), findsNothing);
        expect(
          find.text('Nenhum aparelho cadastrado para este cliente.'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('customerDetail.newOrderButton'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('alerta de duplicados móvel preserva o diálogo e os modais', (
      tester,
    ) async {
      final repo = customerRepository();
      final deviceRepo = devicesRepository(
        devices: [
          buildCustomerDeviceSummary(
            id: 501,
            code: 'AP-501',
            customerId: 10,
            duplicateCandidateIds: const [504],
          ),
          buildCustomerDeviceSummary(
            id: 504,
            code: 'AP-504',
            customerId: 10,
            duplicateCandidateIds: const [501],
          ),
        ],
      );

      await pumpMobileDetail(
        tester,
        customerRepository: repo,
        deviceRepository: deviceRepo,
      );

      final duplicatesChip = find.bySemanticsIdentifier(
        'customerDetail.duplicatesChip',
      );
      await tester.ensureVisible(duplicatesChip);
      await tester.tap(duplicatesChip);
      await tester.pumpAndSettle();
      expect(find.text('Possíveis duplicados'), findsOneWidget);
      expect(find.text('Unificar'), findsOneWidget);
      await tester.tap(
        find.bySemanticsIdentifier('customerDetail.unifyButton.AP-501'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unificar aparelhos físicos'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('customerDetail.unifyConfirm'),
        findsOneWidget,
      );
      await tester.tap(
        find.bySemanticsIdentifier('customerDetail.unifyCancel'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unificar aparelhos físicos'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
