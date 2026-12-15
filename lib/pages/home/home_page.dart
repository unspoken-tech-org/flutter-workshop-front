import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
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
import 'package:flutter_workshop_front/widgets/design_system/ws_fab.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/widgets/shared/update_dialog.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  static const route = '/home';

  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with RefreshOnReturn<HomePage> {
  static const double _mobileBreakpoint = 800;
  static const double _wideHeaderBreakpoint = 900;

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

  void _openSearch(BuildContext context, String term) {
    unawaited(
      WsNavigator.pushServiceOrdersList(
        context,
        query: ServiceOrderQuery(q: term),
      ),
    );
  }

  Widget _newOrderButton(BuildContext context) {
    return Semantics(
      identifier: 'home.newOrder',
      button: true,
      child: FilledButton.icon(
        onPressed: () => unawaited(WsNavigator.pushNewServiceOrder(context)),
        icon: const Icon(Symbols.add, size: 18),
        label: const Text('Nova OS'),
      ),
    );
  }

  Widget _newOrderFab(BuildContext context) {
    return WsFab(
      semanticsIdentifier: 'home.newOrder',
      tooltip: 'Nova OS',
      onPressed: () => unawaited(WsNavigator.pushNewServiceOrder(context)),
    );
  }

  Widget _header(BuildContext context) {
    const title = 'Início';
    const subtitle = 'Resumo das ordens de serviço e pendências da oficina';

    return LayoutBuilder(
      builder: (context, constraints) {
        final search = _HomeSearchField(
          onSubmitted: (term) => _openSearch(context, term),
        );
        if (constraints.maxWidth >= _wideHeaderBreakpoint) {
          return WsPageHeader(
            title: title,
            subtitle: subtitle,
            action: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: WsSpacing.md,
              children: [
                SizedBox(width: 420, child: search),
                _newOrderButton(context),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WsSpacing.md,
          children: [
            WsPageHeader(
              title: title,
              subtitle: subtitle,
              action: _newOrderButton(context),
            ),
            search,
          ],
        );
      },
    );
  }

  Widget _workspace({
    required bool isMobile,
    required HomeDashboardController controller,
  }) {
    final recentOrders = RecentOrdersSection(
      orders: controller.recentOrders,
      onOrderTap: (order) =>
          unawaited(WsNavigator.pushServiceOrderDetails(context, order.id)),
      onViewAllTap: () => unawaited(WsNavigator.pushServiceOrdersList(context)),
      compact: isMobile,
    );

    final alerts = controller.statistics?.operationalAlerts;
    if (alerts == null) return recentOrders;

    final alertsSection = OperationalAlertsSection(
      alerts: alerts,
      onAlertTap: (query) =>
          unawaited(WsNavigator.pushServiceOrdersList(context, query: query)),
      compact: isMobile,
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.lg,
        children: [alertsSection, recentOrders],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 1040) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: WsSpacing.xl,
            children: [alertsSection, recentOrders],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 20,
          children: [
            Expanded(flex: 8, child: recentOrders),
            Expanded(flex: 3, child: alertsSection),
          ],
        );
      },
    );
  }

  Widget _content(
    BuildContext context,
    HomeDashboardController controller, {
    required bool isMobile,
  }) {
    if (controller.isLoading && controller.statistics == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final sections = <Widget>[];
    if (!isMobile && controller.duplicateGroupsCount > 0) {
      sections.add(
        DuplicatesHygieneBanner(
          pendingCount: controller.duplicateGroupsCount,
          onReview: () => unawaited(WsNavigator.pushDuplicateMerge(context)),
        ),
      );
    }

    if (controller.statistics case final statistics?) {
      sections.add(
        DashboardStatsSection(
          statistics: statistics,
          attentionCount: controller.attentionCount,
          compact: isMobile,
          onStatTap: (query) => unawaited(
            WsNavigator.pushServiceOrdersList(context, query: query),
          ),
        ),
      );
    } else {
      sections.add(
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
      );
    }

    sections.add(_workspace(isMobile: isMobile, controller: controller));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: isMobile ? WsSpacing.lg : WsSpacing.xl,
      children: sections,
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < _mobileBreakpoint;

    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<HomeDashboardController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          floatingActionButton: isMobile ? _newOrderFab(context) : null,
          floatingActionButtonLocation: isMobile
              ? FloatingActionButtonLocation.endFloat
              : null,
          child: Consumer<HomeDashboardController>(
            builder: (context, controller, _) {
              if (isMobile) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    WsSpacing.lg,
                    WsSpacing.lg,
                    WsSpacing.lg,
                    96,
                  ),
                  child: _content(context, controller, isMobile: true),
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: WsSpacing.pageMargin,
                      vertical: WsSpacing.lg,
                    ),
                    decoration: const BoxDecoration(
                      color: WsColors.surface,
                      border: Border(
                        bottom: BorderSide(color: WsColors.border),
                      ),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: WsSpacing.pageMaxWidth,
                        ),
                        child: _header(context),
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: WsSpacing.pageMargin,
                        vertical: WsSpacing.xl,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: WsSpacing.pageMaxWidth,
                          ),
                          child: _content(context, controller, isMobile: false),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Barra de busca de OS do cabeçalho da Início (desktop): só a barra, sem
/// dropdown; Enter com termo não vazio abre a listagem com `q` já aplicado.
class _HomeSearchField extends StatefulWidget {
  final ValueChanged<String> onSubmitted;

  const _HomeSearchField({required this.onSubmitted});

  @override
  State<_HomeSearchField> createState() => _HomeSearchFieldState();
}

class _HomeSearchFieldState extends State<_HomeSearchField> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChanged() => setState(() {});

  void _submit(String value) {
    final term = value.trim();
    if (term.isEmpty) return;
    widget.onSubmitted(term);
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focusNode.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(
          color: focused ? WsColors.primary : WsColors.border,
          width: focused ? 1.5 : 1,
        ),
        boxShadow: focused
            ? [
                BoxShadow(
                  color: WsColors.primary.withValues(alpha: 0.15),
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Row(
        spacing: WsSpacing.sm,
        children: [
          const Icon(Symbols.search, size: 18, color: WsColors.textMuted),
          Expanded(
            child: Semantics(
              identifier: 'home.search',
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                maxLines: 1,
                textInputAction: TextInputAction.search,
                onSubmitted: _submit,
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Buscar OS por nº, AP, cliente ou telefone',
                  hintStyle: WsTextStyles.bodySm.copyWith(
                    color: WsColors.textMuted,
                  ),
                  filled: false,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: WsColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(WsRadius.xs),
              border: Border.all(color: WsColors.border),
            ),
            child: Text(
              'Enter',
              style: WsTextStyles.labelMd.copyWith(
                fontFamily: WsFonts.mono,
                color: WsColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
