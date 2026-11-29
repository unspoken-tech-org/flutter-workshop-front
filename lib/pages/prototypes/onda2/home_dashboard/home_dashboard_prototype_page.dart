import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/home_dashboard_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/widgets/dashboard_stats_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/widgets/duplicates_hygiene_banner.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/widgets/recent_orders_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/widgets/onda2_prototype_scaffold.dart';
import 'package:go_router/go_router.dart';

class HomeDashboardPrototypePage extends StatelessWidget {
  static const String route = 'prototypes_onda2_home_dashboard';

  const HomeDashboardPrototypePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Onda2PrototypeScaffold(
      backgroundColor: WsColors.surfaceSubtle,
      child: HomeDashboardContent(),
    );
  }
}

class HomeDashboardContent extends StatelessWidget {
  const HomeDashboardContent({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 24,
            children: [
              _DashboardHeader(
                onNewOrderTap: () =>
                    context.push('/prototypes/onda2/new-order'),
              ),
              DuplicatesHygieneBanner(
                pendingCount: HomeDashboardMockData.pendingDuplicatesCount,
                onReview: () => context.push('/prototypes/onda2/duplicates'),
              ),
              DashboardStatsSection(
                stats: HomeDashboardMockData.stats,
                onStatTap: (stat) => context.push(stat.targetRoute),
              ),
              RecentOrdersSection(
                orders: HomeDashboardMockData.recentOrders,
                onOrderTap: (_) => WsNavigator.pushOnda2OrderDetails(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final VoidCallback onNewOrderTap;

  const _DashboardHeader({required this.onNewOrderTap});

  @override
  Widget build(BuildContext context) {
    return WsPageHeader(
      title: 'Início',
      subtitle: 'Resumo das ordens de serviço e pendências da oficina',
      action: Semantics(
        identifier: 'proto.homeDashboard.newOrder',
        child: FilledButton.icon(
          onPressed: onNewOrderTap,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Nova OS'),
        ),
      ),
    );
  }
}
