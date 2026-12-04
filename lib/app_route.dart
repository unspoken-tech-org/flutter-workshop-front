import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/route/ws_route_observer.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/models/device/device_query.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/bootstrap_error/bootstrap_error_page.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/duplicate_merge_page.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/all_customers_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_detail_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/customer_register_page.dart';
import 'package:flutter_workshop_front/pages/devices/all_devices/all_devices_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_details/device_details_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/device_register_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/device_register_route_args.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/not_found_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:flutter_workshop_front/pages/settings/settings_page.dart';
import 'package:flutter_workshop_front/pages/setup/setup_page.dart';
import 'package:flutter_workshop_front/pages/splash/splash_page.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:go_router/go_router.dart';

String? resolveAuthRedirect(AuthRouteState authState, String matchedLocation) {
  final isSplashRoute = matchedLocation == SplashPage.route;
  final isSetupRoute = matchedLocation == SetupPage.route;
  final isBootstrapErrorRoute = matchedLocation == BootstrapErrorPage.route;

  switch (authState) {
    case AuthRouteState.restoring:
      return isSplashRoute ? null : SplashPage.route;
    case AuthRouteState.needsSetup:
      return isSetupRoute ? null : SetupPage.route;
    case AuthRouteState.offline:
    case AuthRouteState.storageError:
      return isBootstrapErrorRoute ? null : BootstrapErrorPage.route;
    case AuthRouteState.authenticated:
      if (isSplashRoute || isSetupRoute || isBootstrapErrorRoute) {
        return HomePage.route;
      }
      return null;
  }
}

GoRouter buildRouter(
  AuthNotifier authNotifier, {
  @visibleForTesting List<RouteBase>? routesOverride,
}) {
  return GoRouter(
    navigatorKey: SnackBarUtil().navigatorKey,
    initialLocation: HomePage.route,
    observers: [wsRouteObserver],
    routes: routesOverride ?? _routes,
    refreshListenable: authNotifier,
    redirect: (context, state) =>
        resolveAuthRedirect(authNotifier.state, state.matchedLocation),
    errorBuilder: (context, state) => const NotFoundPage(),
  );
}

List<RouteBase> _routes = [
  GoRoute(
    path: SplashPage.route,
    name: SplashPage.route,
    builder: (context, state) => const SplashPage(),
  ),
  GoRoute(
    path: HomePage.route,
    name: HomePage.route,
    builder: (context, state) => const HomePage(),
  ),
  GoRoute(
    path: SetupPage.route,
    name: SetupPage.route,
    builder: (context, state) => const SetupPage(),
  ),
  GoRoute(
    path: BootstrapErrorPage.route,
    name: BootstrapErrorPage.route,
    builder: (context, state) => const BootstrapErrorPage(),
  ),
  GoRoute(
    path: '/customer/all',
    name: AllCustomersPage.route,
    builder: (context, state) => const AllCustomersPage(),
  ),
  GoRoute(
    path: '/customer/register',
    name: CustomerRegisterPage.route,
    builder: (context, state) => const CustomerRegisterPage(),
  ),
  GoRoute(
    path: '/customer/:id',
    name: CustomerDetailPage.route,
    builder: (context, state) {
      final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
      return CustomerDetailPage(customerId: id);
    },
  ),
  GoRoute(
    path: '/customer-devices/duplicates',
    name: DuplicateMergePage.route,
    builder: (context, state) => const DuplicateMergePage(),
  ),
  GoRoute(
    path: '/service-orders',
    name: ServiceOrdersListPage.route,
    builder: (context, state) {
      final extra = state.extra as ServiceOrderQuery?;
      final base = extra ?? const ServiceOrderQuery(size: 12);
      // Deep link `/service-orders?alert=READY_AWAITING_PICKUP|WITHOUT_CONTACT`
      // (E2E e atalhos externos). Sem o parâmetro, o `alert` do extra vale.
      final alertParam = state.uri.queryParameters['alert'];
      if (alertParam == null) {
        return ServiceOrdersListPage(initialQuery: base);
      }
      final alert = ServiceOrderAlert.tryParse(alertParam);
      return ServiceOrdersListPage(
        initialQuery: base.copyWith(alert: alert, clearAlert: alert == null),
      );
    },
  ),
  GoRoute(
    path: '/service-orders/new',
    name: NewServiceOrderPage.route,
    builder: (context, state) {
      return NewServiceOrderPage(
        customerId: NewServiceOrderPage.customerIdFrom(state.uri),
        customerDeviceId: NewServiceOrderPage.customerDeviceIdFrom(state.uri),
        originOrderId: NewServiceOrderPage.originOrderIdFrom(state.uri),
        startAtOrderStep: NewServiceOrderPage.startAtOrderStepFrom(state.uri),
      );
    },
  ),
  GoRoute(
    path: '/service-orders/:id',
    name: ServiceOrderDetailsPage.route,
    builder: (context, state) {
      final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
      return ServiceOrderDetailsPage(orderId: id);
    },
  ),
  GoRoute(
    path: '/device/register',
    name: DeviceRegisterPage.route,
    builder: (context, state) {
      final args = DeviceRegisterRouteArgs.fromRoute(state.uri, state.extra);
      return DeviceRegisterPage(
        customerId: args.customerId,
        customerName: args.customerName,
      );
    },
  ),
  GoRoute(
    path: '/device/all',
    name: AllDevicesPage.route,
    builder: (context, state) {
      final query = state.extra as DeviceQuery?;
      return AllDevicesPage(query: query);
    },
  ),
  GoRoute(
    path: '/device/:id',
    name: DeviceDetailsPage.route,
    builder: (context, state) {
      final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
      return DeviceDetailsPage(deviceId: id);
    },
  ),
  GoRoute(
    path: SettingsPage.route,
    name: SettingsPage.route,
    builder: (context, state) => const SettingsPage(),
  ),
];
