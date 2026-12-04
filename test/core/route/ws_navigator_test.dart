import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/device_register_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/device_register_route_args.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:go_router/go_router.dart';

class _Captured {
  Uri? uri;
  Object? extra;
  DeviceRegisterRouteArgs? args;
}

GoRouter _router(_Captured captured, void Function(BuildContext) onPush) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => onPush(context),
            child: const Text('go'),
          ),
        ),
      ),
      GoRoute(
        // Mesmo path/name da rota real em app_route.dart.
        path: '/device/register',
        name: DeviceRegisterPage.route,
        builder: (context, state) {
          captured
            ..uri = state.uri
            ..extra = state.extra
            ..args = DeviceRegisterRouteArgs.fromRoute(state.uri, state.extra);
          return const Scaffold(body: Text('device-register'));
        },
      ),
    ],
  );
}

Future<_Captured> _push(
  WidgetTester tester,
  void Function(BuildContext) onPush,
) async {
  final captured = _Captured();
  await tester.pumpWidget(
    MaterialApp.router(routerConfig: _router(captured, onPush)),
  );
  await tester.tap(find.text('go'));
  await tester.pumpAndSettle();
  expect(find.text('device-register'), findsOneWidget);
  return captured;
}

void main() {
  group('WsNavigator.pushDeviceRegister', () {
    testWidgets('envia customerId na query e customerName apenas via extra', (
      tester,
    ) async {
      final captured = await _push(
        tester,
        (context) => WsNavigator.pushDeviceRegister(
          context,
          customerId: 10,
          customerName: 'Maria',
        ),
      );

      expect(captured.uri.toString(), '/device/register?customerId=10');
      expect(captured.uri.toString(), isNot(contains('customerName')));
      expect(captured.uri.toString(), isNot(contains('Maria')));
      expect(captured.extra, isA<DeviceRegisterExtra>());
      expect(captured.args?.customerId, 10);
      expect(captured.args?.customerName, 'Maria');
    });

    testWidgets('sem argumentos gera URI limpa, sem customerId=null', (
      tester,
    ) async {
      final captured = await _push(
        tester,
        (context) => WsNavigator.pushDeviceRegister(context),
      );

      expect(captured.uri.toString(), '/device/register');
      expect(captured.uri?.queryParameters, isEmpty);
      expect(captured.args?.customerId, isNull);
      expect(captured.args?.customerName, isNull);
    });
  });

  group('WsNavigator.pushNewServiceOrder', () {
    GoRouter router(void Function(BuildContext) onPush) {
      return GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: TextButton(
                onPressed: () => onPush(context),
                child: const Text('go'),
              ),
            ),
          ),
          GoRoute(
            // Mesmo path/name da rota real em app_route.dart.
            path: '/service-orders/new',
            name: NewServiceOrderPage.route,
            builder: (context, state) =>
                Scaffold(body: Text(state.uri.toString())),
          ),
        ],
      );
    }

    testWidgets('envia customerId na query quando informado', (tester) async {
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router(
            (context) =>
                WsNavigator.pushNewServiceOrder(context, customerId: 10),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(find.text('/service-orders/new?customerId=10'), findsOneWidget);
    });

    testWidgets('envia aparelho físico e OS de origem na query (A13)', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router(
            (context) => WsNavigator.pushNewServiceOrder(
              context,
              customerId: 10,
              customerDeviceId: 501,
              originOrderId: 1001,
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          '/service-orders/new?customerId=10&customerDeviceId=501&originOrderId=1001',
        ),
        findsOneWidget,
      );
    });

    testWidgets('startAtOrderStep entra na query quando informado', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router(
            (context) => WsNavigator.pushNewServiceOrder(
              context,
              customerId: 10,
              customerDeviceId: 501,
              startAtOrderStep: true,
            ),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          '/service-orders/new?customerId=10&customerDeviceId=501&startAtOrderStep=true',
        ),
        findsOneWidget,
      );
    });

    testWidgets('sem customerId gera URI limpa, sem customerId=null', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router(
            (context) => WsNavigator.pushNewServiceOrder(context),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();

      expect(find.text('/service-orders/new'), findsOneWidget);
    });
  });

  group('NewServiceOrderPage.customerIdFrom', () {
    test('lê customerId inteiro da query', () {
      expect(
        NewServiceOrderPage.customerIdFrom(
          Uri.parse('/service-orders/new?customerId=42'),
        ),
        42,
      );
    });

    test('ignora customerId ausente ou inválido', () {
      expect(
        NewServiceOrderPage.customerIdFrom(Uri.parse('/service-orders/new')),
        isNull,
      );
      expect(
        NewServiceOrderPage.customerIdFrom(
          Uri.parse('/service-orders/new?customerId=abc'),
        ),
        isNull,
      );
    });
  });

  group(
    'NewServiceOrderPage.customerDeviceIdFrom e originOrderIdFrom (A13)',
    () {
      test('lê o aparelho físico e a OS de origem da query', () {
        final uri = Uri.parse(
          '/service-orders/new?customerDeviceId=501&originOrderId=1001',
        );
        expect(NewServiceOrderPage.customerDeviceIdFrom(uri), 501);
        expect(NewServiceOrderPage.originOrderIdFrom(uri), 1001);
      });

      test('ignora parâmetros ausentes ou inválidos', () {
        final empty = Uri.parse('/service-orders/new');
        expect(NewServiceOrderPage.customerDeviceIdFrom(empty), isNull);
        expect(NewServiceOrderPage.originOrderIdFrom(empty), isNull);

        final invalid = Uri.parse(
          '/service-orders/new?customerDeviceId=x&originOrderId=null',
        );
        expect(NewServiceOrderPage.customerDeviceIdFrom(invalid), isNull);
        expect(NewServiceOrderPage.originOrderIdFrom(invalid), isNull);
      });
    },
  );

  group('DeviceRegisterRouteArgs.fromRoute', () {
    test('lê customerId da query e customerName do extra', () {
      final args = DeviceRegisterRouteArgs.fromRoute(
        Uri.parse('/device/register?customerId=7'),
        const DeviceRegisterExtra(customerName: 'Ana'),
      );
      expect(args.customerId, 7);
      expect(args.customerName, 'Ana');
    });

    test('ignora customerName vindo da query string (deep-link legado)', () {
      final args = DeviceRegisterRouteArgs.fromRoute(
        Uri.parse('/device/register?customerId=7&customerName=Ana'),
        null,
      );
      expect(args.customerId, 7);
      expect(args.customerName, isNull);
    });

    test('extra de outro tipo e customerId inválido viram null', () {
      final args = DeviceRegisterRouteArgs.fromRoute(
        Uri.parse('/device/register?customerId=null'),
        'Ana',
      );
      expect(args.customerId, isNull);
      expect(args.customerName, isNull);
    });
  });
}
