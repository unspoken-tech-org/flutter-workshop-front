import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/cards_catalog/cards_catalog_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/navigation_shell/navigation_shell_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/customers_list_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/home_dashboard_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/new_service_order_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/onda2_prototypes_hub_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/service_order_details_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_prototype_page.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  runApp(const Onda2PrototypesApp());
}

class Onda2PrototypesApp extends StatefulWidget {
  const Onda2PrototypesApp({super.key});

  @override
  State<Onda2PrototypesApp> createState() => _Onda2PrototypesAppState();
}

class _Onda2PrototypesAppState extends State<Onda2PrototypesApp> {
  late final GoRouter _router = _buildPrototypesRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => WsDrawerController(),
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'Protótipos Onda 2',
        theme: WsTheme.light(),
        scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
        routerConfig: _router,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
      ),
    );
  }
}

GoRouter _buildPrototypesRouter() {
  return GoRouter(
    navigatorKey: SnackBarUtil().navigatorKey,
    initialLocation: '/prototypes/onda2',
    routes: [
      GoRoute(
        path: '/prototypes/onda2',
        name: Onda2PrototypesHubPage.route,
        builder: (context, state) => const Onda2PrototypesHubPage(),
      ),
      GoRoute(
        path: '/prototypes/onda2/new-order',
        name: NewServiceOrderPrototypePage.route,
        builder: (context, state) => const NewServiceOrderPrototypePage(),
      ),
      GoRoute(
        path: '/prototypes/onda2/order-details',
        name: ServiceOrderDetailsPrototypePage.route,
        builder: (context, state) => const ServiceOrderDetailsPrototypePage(),
      ),
      GoRoute(
        path: '/prototypes/onda2/customer-devices',
        name: CustomerDevicesPrototypePage.route,
        builder: (context, state) => const CustomerDevicesPrototypePage(),
      ),
      GoRoute(
        path: '/prototypes/onda2/duplicates',
        name: DuplicateMergePrototypePage.route,
        builder: (context, state) => const DuplicateMergePrototypePage(),
      ),
      GoRoute(
        path: '/prototypes/onda2/home-dashboard',
        name: HomeDashboardPrototypePage.route,
        builder: (context, state) => const HomeDashboardPrototypePage(),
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
            initialStatus: parsedStatus == StatusEnum.unknown
                ? null
                : parsedStatus,
          );
        },
      ),
      GoRoute(
        path: '/prototypes/onda2/customers-list',
        name: CustomersListPrototypePage.route,
        builder: (context, state) => const CustomersListPrototypePage(),
      ),
      GoRoute(
        path: '/prototypes/onda2/cards-catalog',
        name: CardsCatalogPrototypePage.route,
        builder: (context, state) => const CardsCatalogPrototypePage(),
      ),
      GoRoute(
        path: '/prototypes/onda2/navigation-shell',
        name: NavigationShellPrototypePage.route,
        builder: (context, state) => const NavigationShellPrototypePage(),
      ),
    ],
    errorBuilder: (context, state) => const Onda2PrototypesHubPage(),
  );
}
