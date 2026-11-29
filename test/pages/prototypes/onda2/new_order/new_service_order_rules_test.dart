import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/models/new_order_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/new_service_order_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/service_order_details_prototype_page.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

Finder _bySemId(String id) {
  return find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.identifier == id,
  );
}

void _expectNoException(WidgetTester tester) {
  final err = tester.takeException();
  if (err is FlutterError) {
    expect(err, isNull, reason: err.toStringDeep());
  } else {
    expect(err, isNull);
  }
}

Widget _buildTestApp() {
  final router = GoRouter(
    initialLocation: '/new-order',
    routes: [
      GoRoute(
        path: '/new-order',
        name: NewServiceOrderPrototypePage.route,
        builder: (_, _) => const NewServiceOrderPrototypePage(),
      ),
      GoRoute(
        path: '/order-details',
        name: ServiceOrderDetailsPrototypePage.route,
        builder: (_, _) => const ServiceOrderDetailsPrototypePage(),
      ),
    ],
  );
  return ChangeNotifierProvider(
    create: (_) => WsDrawerController(),
    child: MaterialApp.router(
      theme: WsTheme.light(),
      scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
      routerConfig: router,
    ),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
  });

  group('NewOrderMockData.lookupCustomers (B11 / D-6)', () {
    test('finds customer and matched device by AP-XXXX', () {
      final results = NewOrderMockData.lookupCustomers('AP-0482');
      expect(results, hasLength(1));
      expect(results.first.customer.id, 101);
      expect(results.first.matchedDevice?.apCode, 'AP-0482');
    });

    test('finds customer and matched device by OS-XXXX or order number', () {
      final byPrefix = NewOrderMockData.lookupCustomers('OS-1089');
      expect(byPrefix, hasLength(1));
      expect(byPrefix.first.customer.id, 102);
      expect(byPrefix.first.matchedDevice?.apCode, 'AP-0190');
      expect(byPrefix.first.matchedOrderId, 1089);

      final byNumber = NewOrderMockData.lookupCustomers('918');
      expect(byNumber, hasLength(1));
      expect(byNumber.first.customer.id, 101);
      expect(byNumber.first.matchedDevice?.apCode, 'AP-0315');
    });

    test('finds customer by name, phone digits, and document', () {
      expect(NewOrderMockData.lookupCustomers('Ana Paula').length, 1);
      expect(NewOrderMockData.lookupCustomers('982104405').length, 1);
      expect(NewOrderMockData.lookupCustomers('312.458').length, 1);
    });
  });

  group('NewServiceOrderPrototypePage widget rules (B1-B11)', () {
    testWidgets(
      'B5/B6/B11: clean header, no Atalho rapido/Exemplos, unified search filters Step 1 and preselects Step 2',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        expect(find.text('Nova Ordem de Serviço'), findsOneWidget);
        expect(find.textContaining('Fluxo de Balcão'), findsNothing);
        expect(find.textContaining('Atalho rápido'), findsNothing);
        expect(find.textContaining('Exemplos rápidos'), findsNothing);

        final searchField = find.descendant(
          of: _bySemId('proto.newOrder.customerSearch'),
          matching: find.byType(TextField),
        );
        await tester.enterText(searchField, 'AP-0482');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        // Badge AP-0482 visible and only Carlos Eduardo Silva remains
        expect(find.text('AP-0482'), findsAtLeastNWidgets(1));
        expect(find.text('Carlos Eduardo Silva'), findsOneWidget);
        expect(find.text('Ana Paula Ferreira'), findsNothing);

        // Selecting customer goes to Step 2 with AP-0482 highlighted/preselected
        await tester.tap(_bySemId('proto.newOrder.customerCard.101'));
        await tester.pumpAndSettle();

        expect(find.text('Encontrado pela busca'), findsOneWidget);
        expect(find.text('Continuar com aparelho'), findsOneWidget);
        _expectNoException(tester);
      },
    );

    testWidgets(
      'B4/B8: blocks open-order and disposed devices, highlights Clonar Aparelho and links open OS',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        // Customer 101 has AP-0499 with open order #1110
        await tester.tap(_bySemId('proto.newOrder.customerCard.101'));
        await tester.pumpAndSettle();

        expect(find.text('+ Outro aparelho igual'), findsNothing);
        expect(find.text('Clonar Aparelho'), findsAtLeastNWidgets(1));
        expect(find.text('Na oficina · OS #1110'), findsOneWidget);
        expect(
          _bySemId('proto.newOrder.openExistingOrder.AP-0499'),
          findsOneWidget,
        );
        expect(_bySemId('proto.newOrder.selectDevice.AP-0499'), findsNothing);

        // Switch to customer 102 who has disposed AP-0191
        await tester.tap(_bySemId('proto.newOrder.backToStep1'));
        await tester.pumpAndSettle();
        await tester.tap(_bySemId('proto.newOrder.customerCard.102'));
        await tester.pumpAndSettle();

        expect(find.text('Descartado'), findsAtLeastNWidgets(1));
        expect(_bySemId('proto.newOrder.selectDevice.AP-0191'), findsNothing);
        expect(_bySemId('proto.newOrder.cloneDevice.AP-0191'), findsOneWidget);
        _expectNoException(tester);
      },
    );

    testWidgets('B1: revision section is hidden for first-entry (new) device', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(_bySemId('proto.newOrder.customerCard.101'));
      await tester.pumpAndSettle();

      // Clone AP-0482 to create a new physical device (1st entry)
      final cloneBtn = _bySemId('proto.newOrder.cloneDevice.AP-0482');
      await tester.ensureVisible(cloneBtn);
      await tester.tap(cloneBtn);
      await tester.pumpAndSettle();

      final labelField = find.descendant(
        of: _bySemId('proto.newOrder.newDeviceLabel'),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(labelField, 'Nova furadeira reserva');
      await tester.pumpAndSettle();

      final confirmBtn = _bySemId('proto.newOrder.confirmNewDevice');
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      expect(find.text('Passo 3 — Dados da Ordem de Serviço'), findsOneWidget);
      expect(_bySemId('proto.newOrder.revisionSwitch'), findsNothing);
      expect(_bySemId('proto.newOrder.inspectionFeeInput'), findsOneWidget);
      _expectNoException(tester);
    });

    testWidgets(
      'B2/B3/B10: expired warranty device asks confirmation, links origin order and locks inspection fee',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(_bySemId('proto.newOrder.customerCard.101'));
        await tester.pumpAndSettle();

        // AP-0315 has expired warranty from OS #918
        final selectExpired = _bySemId('proto.newOrder.selectDevice.AP-0315');
        await tester.ensureVisible(selectExpired);
        await tester.tap(selectExpired);
        await tester.pumpAndSettle();

        // Starts unchecked with editable fee
        expect(_bySemId('proto.newOrder.inspectionFeeInput'), findsOneWidget);

        // Turning on revision opens expired-warranty confirmation dialog
        final revisionSwitch = _bySemId('proto.newOrder.revisionSwitch');
        await tester.ensureVisible(revisionSwitch);
        await tester.tap(revisionSwitch);
        await tester.pumpAndSettle();

        expect(find.textContaining('A garantia venceu em'), findsOneWidget);
        await tester.tap(
          _bySemId('proto.newOrder.revisionExpiredDialog.confirm'),
        );
        await tester.pumpAndSettle();

        // Now linked to OS #918 and fee is blocked at R$ 0,00
        expect(find.textContaining('Vinculada à OS #918'), findsOneWidget);
        expect(
          _bySemId('proto.newOrder.inspectionFeeBlockedInput'),
          findsOneWidget,
        );
        expect(
          find.text('Revisão é sem cobrança. Desmarque a revisão para cobrar.'),
          findsOneWidget,
        );
        _expectNoException(tester);
      },
    );

    testWidgets(
      'B7: quick customer registration supports up to 3 secondary phones',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(_buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(_bySemId('proto.newOrder.toggleQuickCustomer'));
        await tester.pumpAndSettle();

        final addPhoneBtn = _bySemId('secondaryPhone.add');
        expect(addPhoneBtn, findsOneWidget);

        for (var i = 0; i < 3; i++) {
          await tester.ensureVisible(addPhoneBtn);
          await tester.tap(addPhoneBtn);
          await tester.pumpAndSettle();
        }

        // At limit 3, add button disappears
        expect(addPhoneBtn, findsNothing);
        expect(_bySemId('secondaryPhone.2'), findsOneWidget);
        _expectNoException(tester);
      },
    );

    testWidgets('renders cleanly at 420px mobile width across steps', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();
      _expectNoException(tester);

      final customerCard = _bySemId('proto.newOrder.customerCard.101');
      await tester.ensureVisible(customerCard);
      await tester.tap(customerCard);
      await tester.pumpAndSettle();
      _expectNoException(tester);

      final selectBtn = _bySemId('proto.newOrder.selectDevice.AP-0482');
      await tester.ensureVisible(selectBtn);
      await tester.tap(selectBtn);
      await tester.pumpAndSettle();
      _expectNoException(tester);
    });
  });
}
