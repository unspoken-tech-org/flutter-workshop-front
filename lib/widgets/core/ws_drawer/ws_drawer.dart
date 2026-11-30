import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/all_customers_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_detail_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_register/customer_register_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_details/device_details_page.dart';
import 'package:flutter_workshop_front/pages/devices/device_register/device_register_page.dart';
import 'package:flutter_workshop_front/pages/devices/all_devices/all_devices_page.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customer_devices/customer_devices_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/customers_list_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/home_dashboard_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/new_order/new_service_order_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/onda2_prototypes_hub_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/service_order_details_prototype_page.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_prototype_page.dart';
import 'package:flutter_workshop_front/pages/setup/setup_page.dart';
import 'package:flutter_workshop_front/services/auth/auth_service.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/widgets/ws_drawer_item.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:flutter_workshop_front/widgets/shared/update_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';
import 'package:provider/provider.dart';

class WsDrawer extends StatelessWidget {
  final String currentRoute;
  const WsDrawer({super.key, required this.currentRoute});

  static const double expandedWidth = 250;
  static const double collapsedWidth = 50;

  @override
  Widget build(BuildContext context) {
    final isExpanded = context.watch<WsDrawerController>().isExpanded;
    final controller = context.read<WsDrawerController>();
    final router = GoRouter.of(context);
    // The route stack is empty on the error page of an unknown deep link.
    final canPop =
        router.routerDelegate.currentConfiguration.isNotEmpty &&
        router.canPop();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          right: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
      ),
      child: ClipRect(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            SizedBox(
              height: 36,
              child: canPop
                  ? Container(
                      padding: const EdgeInsets.only(left: 5),
                      child: BackButton(
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.all(
                            Colors.transparent,
                          ),
                          foregroundColor: WidgetStateProperty.all(
                            Colors.black,
                          ),
                        ),
                        onPressed: () => GoRouter.of(context).pop(),
                      ),
                    )
                  : null,
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              // Expanded, the header takes the full drawer width so the title
              // wraps instead of pushing the collapse button out of view; the
              // scroll view only absorbs the width animation.
              child: Container(
                width: isExpanded ? WsDrawer.expandedWidth : null,
                height: 70,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: isExpanded
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.business, size: 30),
                    if (isExpanded) ...[
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Text(
                          'Eletroluk WorkShop',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            height: 1.15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Semantics(
                        identifier: 'drawer.toggle',
                        child: IconButton(
                          tooltip: 'Alternar menu',
                          onPressed: controller.toggle,
                          icon: const Icon(Icons.chevron_left, size: 20),
                          style: ButtonStyle(
                            backgroundColor: WidgetStateProperty.all(
                              Colors.transparent,
                            ),
                            foregroundColor: WidgetStateProperty.all(
                              Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (!isExpanded)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: SizedBox(
                  height: 36,
                  child: Semantics(
                    identifier: 'drawer.toggle',
                    child: IconButton(
                      tooltip: 'Alternar menu',
                      onPressed: controller.toggle,
                      icon: const Icon(Icons.menu, size: 20),
                      style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.all(
                          Colors.transparent,
                        ),
                        foregroundColor: WidgetStateProperty.all(
                          Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            const Divider(),
            WsDrawerItem(
              currentRoute: currentRoute,
              isExpanded: isExpanded,
              icon: Icons.home,
              title: 'Home',
              semanticsIdentifier: 'drawer.home',
              route: const [HomePage.route],
              onTap: () {
                WsNavigator.pushHome(context);
              },
            ),
            WsDrawerItem(
              currentRoute: currentRoute,
              isExpanded: isExpanded,
              icon: Icons.person,
              title: 'Clientes',
              semanticsIdentifier: 'drawer.customers',
              route: const [
                AllCustomersPage.route,
                CustomerRegisterPage.route,
                CustomerDetailPage.route,
              ],
              onTap: () {
                WsNavigator.pushCustomers(context);
              },
            ),
            WsDrawerItem(
              currentRoute: currentRoute,
              isExpanded: isExpanded,
              icon: Icons.search,
              title: 'Buscar Aparelhos',
              semanticsIdentifier: 'drawer.searchDevices',
              route: const [
                AllDevicesPage.route,
                DeviceDetailsPage.route,
                DeviceRegisterPage.route,
              ],
              onTap: () {
                unawaited(WsNavigator.pushAllDevices(context));
              },
            ),
            const Spacer(),
            WsDrawerItem(
              currentRoute: currentRoute,
              isExpanded: isExpanded,
              icon: Icons.science_outlined,
              title: 'Protótipos Onda 2',
              semanticsIdentifier: 'drawer.prototypesOnda2',
              route: const [
                Onda2PrototypesHubPage.route,
                NewServiceOrderPrototypePage.route,
                ServiceOrderDetailsPrototypePage.route,
                CustomerDevicesPrototypePage.route,
                HomeDashboardPrototypePage.route,
                ServiceOrdersListPrototypePage.route,
                DuplicateMergePrototypePage.route,
                CustomersListPrototypePage.route,
              ],
              onTap: () {
                WsNavigator.pushOnda2PrototypesHub(context);
              },
            ),
            const Divider(),
            WsDrawerItem(
              currentRoute: currentRoute,
              isExpanded: isExpanded,
              icon: Icons.system_update,
              title: 'Atualizações',
              semanticsIdentifier: 'drawer.updates',
              route: const [],
              onTap: () async {
                AppLogger.info('Update', 'Manual update check from drawer');
                final snackBar = SnackBarUtil()
                  ..showInfo('Verificando atualizações...');

                final updateService = context
                    .read<AppDependencies>()
                    .updateService;
                final result = await updateService.checkForUpdates();

                if (!context.mounted) return;

                snackBar.hideCurrent();

                final String errorMessage;
                switch (result) {
                  case UpdateCheckCompleted(info: final updateInfo?):
                    if (updateInfo.hasUpdate) {
                      await UpdateDialog.show(
                        context,
                        updateInfo,
                        updateService,
                      );
                    } else {
                      snackBar.showSuccess('O aplicativo já está atualizado!');
                    }
                    return;
                  case UpdateCheckCompleted():
                    errorMessage = 'Nenhuma versão publicada encontrada.';
                  case UpdateCheckDisabled():
                    errorMessage =
                        'Verificação de atualizações não configurada.';
                  case UpdateCheckFailed(
                    reason: UpdateCheckFailureReason.rateLimited,
                  ):
                    errorMessage =
                        'Limite de verificações atingido. Tente mais tarde.';
                  case UpdateCheckFailed():
                    errorMessage = 'Erro ao verificar atualizações.';
                }
                snackBar.showError(errorMessage);
              },
            ),
            if (AppLogger.canOpenLogDirectory)
              WsDrawerItem(
                currentRoute: currentRoute,
                isExpanded: isExpanded,
                icon: Icons.folder_open,
                title: 'Abrir pasta de logs',
                semanticsIdentifier: 'drawer.logs',
                route: const [],
                onTap: () async {
                  final opened = await AppLogger.openLogDirectory();
                  if (opened) return;
                  SnackBarUtil().showError(
                    'Não foi possível abrir a pasta de logs: '
                    '${AppLogger.logDirectoryPath}',
                  );
                },
              ),
            WsDrawerItem(
              currentRoute: currentRoute,
              isExpanded: isExpanded,
              icon: Icons.logout,
              title: 'Logout',
              semanticsIdentifier: 'drawer.logout',
              route: const [],
              onTap: () async {
                await context.read<AuthService>().logout();
                if (!context.mounted) return;
                context.go(SetupPage.route);
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
