import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/home/home_dashboard_controller.dart';
import 'package:flutter_workshop_front/pages/home/widgets/dashboard_stats_section.dart';
import 'package:flutter_workshop_front/pages/home/widgets/duplicates_hygiene_banner.dart';
import 'package:flutter_workshop_front/pages/home/widgets/operational_alerts_section.dart';
import 'package:flutter_workshop_front/pages/home/widgets/recent_orders_section.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/widgets/shared/update_dialog.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  static const route = '/home';

  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with RefreshOnReturn<HomePage> {
  late final HomeDashboardController _controller;

  @override
  void initState() {
    super.initState();
    _controller = HomeDashboardController(
      serviceOrderRepository: context.read<ServiceOrderRepository>(),
      customerDeviceRepository: context.read<CustomerDeviceRepository>(),
    );
    unawaited(_controller.load());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_checkForUpdatesOnStartup());
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Future<void> refreshOnReturn() => _controller.load();

  Future<void> _checkForUpdatesOnStartup() async {
    final deps = context.read<AppDependencies?>();
    if (deps == null) return;
    final updateService = deps.updateService;
    if (updateService.hasCheckedOnStartup) return;
    updateService.hasCheckedOnStartup = true;
    AppLogger.info('Update', 'Startup update check triggered');

    try {
      final result = await updateService.checkForUpdates();
      final updateInfo = switch (result) {
        UpdateCheckCompleted(:final info) => info,
        UpdateCheckDisabled() || UpdateCheckFailed() => null,
      };

      if (!mounted || updateInfo == null || !updateInfo.hasUpdate) return;

      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted) return;

      await UpdateDialog.show(context, updateInfo, updateService);
    } catch (e, st) {
      debugPrint('[HomePage] Failed to check for updates: $e');
      AppLogger.error(
        'Update',
        'Startup update flow failed',
        error: e,
        stackTrace: st,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<HomeDashboardController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          child: Consumer<HomeDashboardController>(
            builder: (context, controller, _) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: WsSpacing.pageMaxWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 24,
                      children: [
                        WsPageHeader(
                          title: 'Início',
                          subtitle:
                              'Resumo das ordens de serviço e pendências da oficina',
                          action: Semantics(
                            identifier: 'home.newOrder',
                            button: true,
                            child: FilledButton.icon(
                              onPressed: () =>
                                  WsNavigator.pushNewServiceOrder(context),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Nova OS'),
                            ),
                          ),
                        ),
                        if (controller.isLoading &&
                            controller.statistics == null)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else ...[
                          if (controller.duplicateGroupsCount > 0)
                            DuplicatesHygieneBanner(
                              pendingCount: controller.duplicateGroupsCount,
                              onReview: () =>
                                  WsNavigator.pushDuplicateMerge(context),
                            ),
                          if (controller.statistics != null)
                            DashboardStatsSection(
                              statistics: controller.statistics!,
                              onStatTap: (query) => unawaited(
                                WsNavigator.pushServiceOrdersList(
                                  context,
                                  query: query,
                                ),
                              ),
                            )
                          else
                            Center(
                              child: Semantics(
                                identifier: 'home.stats.retry',
                                button: true,
                                child: OutlinedButton.icon(
                                  onPressed: () => unawaited(controller.load()),
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Tentar novamente'),
                                ),
                              ),
                            ),
                          if (controller.statistics?.operationalAlerts
                              case final alerts?)
                            OperationalAlertsSection(
                              alerts: alerts,
                              onAlertTap: (query) => unawaited(
                                WsNavigator.pushServiceOrdersList(
                                  context,
                                  query: query,
                                ),
                              ),
                            ),
                          RecentOrdersSection(
                            orders: controller.recentOrders,
                            onOrderTap: (order) => unawaited(
                              WsNavigator.pushServiceOrderDetails(
                                context,
                                order.id,
                              ),
                            ),
                            onViewAllTap: () => unawaited(
                              WsNavigator.pushServiceOrdersList(context),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
