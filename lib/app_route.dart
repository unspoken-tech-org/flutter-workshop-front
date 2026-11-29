import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/models/device/device_query.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/bootstrap_error/bootstrap_error_page.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/all_customers_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_detail_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/customer_register_page.dart';
import 'package:flutter_workshop_front/pages/devices/all_devices/all_devices_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_details/device_details_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/device_register_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/device_register_route_args.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/customers_list_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/home_dashboard_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/navigation_shell/navigation_shell_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/new_service_order_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/onda2_prototypes_hub_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/service_order_details_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_prototype_page.dart';
import 'package:flutter_workshop_front/pages/setup/setup_page.dart';
import 'package:flutter_workshop_front/pages/splash/splash_page.dart';
import 'package:flutter_workshop_front/pages/not_found_page.dart';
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
    builder: (context, state) {
      return const SplashPage();
    },
  ),
  GoRoute(
    path: HomePage.route,
    name: HomePage.route,
    builder: (context, state) {
      return const HomePage();
    },
  ),
  GoRoute(
    path: SetupPage.route,
    name: SetupPage.route,
    builder: (context, state) {
      return const SetupPage();
    },
  ),
  GoRoute(
    path: BootstrapErrorPage.route,
    name: BootstrapErrorPage.route,
    builder: (context, state) {
      return const BootstrapErrorPage();
    },
  ),
  GoRoute(
    path: '/customer/all',
    name: AllCustomersPage.route,
    builder: (context, state) {
      return const AllCustomersPage();
    },
  ),
  GoRoute(
    path: '/customer/register',
    name: CustomerRegisterPage.route,
    builder: (context, state) {
      return const CustomerRegisterPage();
    },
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
    path: '/prototypes/onda2',
    name: Onda2PrototypesHubPage.route,
    builder: (context, state) {
      return const Onda2PrototypesHubPage();
    },
  ),
  GoRoute(
    path: '/prototypes/onda2/new-order',
    name: NewServiceOrderPrototypePage.route,
    builder: (context, state) {
      return const NewServiceOrderPrototypePage();
    },
  ),
  GoRoute(
    path: '/prototypes/onda2/order-details',
    name: ServiceOrderDetailsPrototypePage.route,
    builder: (context, state) {
      return const ServiceOrderDetailsPrototypePage();
    },
  ),
  GoRoute(
    path: '/prototypes/onda2/customer-devices',
    name: CustomerDevicesPrototypePage.route,
    builder: (context, state) {
      return const CustomerDevicesPrototypePage();
    },
  ),
  GoRoute(
    path: '/prototypes/onda2/duplicates',
    name: DuplicateMergePrototypePage.route,
    builder: (context, state) {
      return const DuplicateMergePrototypePage();
    },
  ),
  GoRoute(
    path: '/prototypes/onda2/home-dashboard',
    name: HomeDashboardPrototypePage.route,
    builder: (context, state) {
      return const HomeDashboardPrototypePage();
    },
  ),
  GoRoute(
    path: '/prototypes/onda2/orders-list',
    name: ServiceOrdersListPrototypePage.route,
    builder: (context, state) {
      final qp = state.uri.queryParameters;
      final statusParam = qp['status'];
      final parsedStatus = statusParam != null
          ? StatusEnum.fromDbName(statusParam)
          : null;
      return ServiceOrdersListPrototypePage(
        initialOnlyOpen: qp['onlyOpen'] == 'true',
        initialHasRevision: qp['hasRevision'] == 'true',
        initialHasUrgency: qp['hasUrgency'] == 'true',
        initialStatus: parsedStatus == StatusEnum.unknown ? null : parsedStatus,
      );
    },
  ),
  GoRoute(
    path: '/prototypes/onda2/customers-list',
    name: CustomersListPrototypePage.route,
    builder: (context, state) {
      return const CustomersListPrototypePage();
    },
  ),
  GoRoute(
    path: '/prototypes/onda2/navigation-shell',
    name: NavigationShellPrototypePage.route,
    builder: (context, state) {
      return const NavigationShellPrototypePage();
    },
  ),
];
