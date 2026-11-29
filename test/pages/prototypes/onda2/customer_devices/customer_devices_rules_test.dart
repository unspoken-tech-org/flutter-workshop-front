import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/widgets/unify_devices_modal.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

Widget _wrapWithProviders(Widget child) {
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (context, state) => child)],
  );
  return ChangeNotifierProvider<WsDrawerController>(
    create: (_) => WsDrawerController(),
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });
  group('CustomerDevices rules (C1-C4)', () {
    test(
      'C2: isWithinWarrantyAt uses only the latest ENTREGUE order, not any historical order',
      () {
        final referenceDate = DateTime(2026, 11, 27);
        final device = ProtoPhysicalDevice(
          code: 'AP-9001',
          type: 'Furadeira',
          brand: 'Bosch',
          model: 'GSB',
          colors: 'Azul',
          orders: [
            // Older order with long warranty still active on referenceDate
            ProtoServiceOrder(
              orderNumber: 100,
              problem: 'Antiga',
              status: StatusEnum.delivered,
              entryDate: DateTime(2026, 10, 1),
              departureDate: DateTime(2026, 10, 5),
              totalValue: Money.fromReais(100),
              warrantyDays: 180,
            ),
            // Latest delivered order with 0 warranty days (or expired)
            ProtoServiceOrder(
              orderNumber: 200,
              problem: 'Recente sem garantia',
              status: StatusEnum.delivered,
              entryDate: DateTime(2026, 11, 1),
              departureDate: DateTime(2026, 11, 10),
              totalValue: Money.fromReais(50),
              warrantyDays: 0,
            ),
          ],
        );

        expect(device.latestDeliveredOrder?.orderNumber, 200);
        expect(device.isWithinWarrantyAt(referenceDate), isFalse);
      },
    );

    test('C1: detects hasOpenOrder and isDisposed correctly', () {
      final devices = CustomerDevicesMockData.initialDevices();
      final freeDevice = devices.firstWhere((d) => d.code == 'AP-0482');
      final openDevice = devices.firstWhere((d) => d.code == 'AP-0519');
      final disposedDevice = devices.firstWhere((d) => d.code == 'AP-0195');

      expect(freeDevice.hasOpenOrder, isFalse);
      expect(freeDevice.isDisposed, isFalse);

      expect(openDevice.hasOpenOrder, isTrue);
      expect(openDevice.openOrder?.orderNumber, 1498);
      expect(openDevice.isDisposed, isFalse);

      expect(disposedDevice.isDisposed, isTrue);
      expect(disposedDevice.hasOpenOrder, isFalse);
    });

    testWidgets(
      'C1 & C4: renders blocked Nova OS on open order, hides on disposed, and uses session-only copy',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _wrapWithProviders(const CustomerDevicesPrototypePage()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Descartado'), findsWidgets);
        expect(find.text('Ver OS #1498'), findsOneWidget);

        // Open duplicates dialog (C4)
        await tester.tap(find.textContaining('possível duplicado'));
        await tester.pumpAndSettle();

        expect(find.text('Pular por agora'), findsOneWidget);
        expect(find.textContaining('apenas nesta sessão'), findsOneWidget);
      },
    );

    testWidgets(
      'C3: UnifyDevicesModal explains copied fields when target has blank label/S/N/notes',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final devices = CustomerDevicesMockData.initialDevices();
        final ap0482 = devices.firstWhere((d) => d.code == 'AP-0482');
        final ap0519 = devices.firstWhere((d) => d.code == 'AP-0519');
        final group = ProtoDuplicateGroup(
          signature: ap0519.modelSignature,
          title: ap0519.fullTitle,
          colors: ap0519.colors,
          // Put AP-0519 first so it is selected as target by default (blank label/S/N)
          devices: [ap0519, ap0482],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: UnifyDevicesModal(group: group)),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining(
            'Campos vazios no destino (etiqueta, S/N e observações)',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('Será copiado para AP-0519:'),
          findsOneWidget,
        );
        expect(find.textContaining('MK-2023-8841'), findsWidgets);
      },
    );
  });
}
