import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/route/ws_route_observer.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_detail_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/widgets/customer_detail_shimmer.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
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
}
