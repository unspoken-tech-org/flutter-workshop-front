import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/home_dashboard_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/widgets/dashboard_stats_section.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/widgets/duplicates_hygiene_banner.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/home_dashboard/widgets/recent_orders_section.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:go_router/go_router.dart';

class HomeDashboardPrototypePage extends StatelessWidget {
  static const String route = 'prototypes_onda2_home_dashboard';

  const HomeDashboardPrototypePage({super.key});

  @override
  Widget build(BuildContext context) {
    return WsScaffold(
      backgroundColor: WsColors.surfaceSubtle,
      child: SingleChildScrollView(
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
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final VoidCallback onNewOrderTap;

  const _DashboardHeader({required this.onNewOrderTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Dashboard de OS',
                style: WsTextStyles.h1.copyWith(color: Colors.grey[800]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: WsColors.primaryTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: WsColors.primaryBorder),
                ),
                child: Text(
                  'Protótipo Onda 2 • Dados fictícios',
                  style: WsTextStyles.caption.copyWith(
                    color: WsColors.primaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          identifier: 'proto.homeDashboard.newOrder',
          child: FilledButton.icon(
            onPressed: onNewOrderTap,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Nova OS'),
          ),
        ),
      ],
    );
  }
}
