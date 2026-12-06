import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/device/device_query.dart';
import 'package:flutter_workshop_front/models/device_statistics/device_statistics.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/home/controllers/home_controller.dart';
import 'package:flutter_workshop_front/pages/home/widgets/data_statistic_card_shimmer.dart';
import 'package:flutter_workshop_front/pages/home/widgets/data_statistic_card_widget.dart';
import 'package:provider/provider.dart';

class DashboardStatsView extends StatelessWidget {
  const DashboardStatsView({super.key});

  void _onPressed(BuildContext context, DeviceQuery filter) async {
    await WsNavigator.pushAllDevices(context, query: filter);
    if (context.mounted) {
      await context.read<HomeController>().getDeviceStatistics();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        spacing: 16,
        children: [
          const Row(
            spacing: 8,
            children: [
              Icon(Icons.analytics_outlined, size: 24),
              Expanded(
                child: Text(
                  'Estatísticas de Aparelhos',
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.cardTitle,
                ),
              ),
            ],
          ),
          Selector<HomeController, (bool, DeviceStatistics?)>(
            selector: (context, controller) =>
                (controller.isLoading, controller.deviceStatistics),
            builder: (context, values, child) {
              final (isLoading, statistics) = values;
              if (isLoading) {
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: List.generate(
                    8,
                    (index) => const DataStatisticCardShimmer(),
                  ),
                );
              }
              if (statistics == null) {
                final controller = context.read<HomeController>();
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          controller.errorMessage ??
                              'Não foi possível carregar as estatísticas.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          identifier: 'home.stats.retry',
                          child: OutlinedButton.icon(
                            onPressed: () {
                              unawaited(controller.getDeviceStatistics());
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Tentar novamente'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DataStatisticCardWidget(
                    title: 'Em revisão',
                    semanticsIdentifier: 'home.stats.revision',
                    value: statistics.revisao.total,
                    iconData: Icons.history,
                    iconColor: Colors.deepPurple.shade700,
                    backgroundIconColor: Colors.deepPurple.shade50,
                    change: statistics.revisao.lastMonth,
                    onPressed: () {
                      _onPressed(context, const DeviceQuery(hasRevision: true));
                    },
                  ),
                  DataStatisticCardWidget(
                    title: 'Urgentes',
                    semanticsIdentifier: 'home.stats.urgent',
                    value: statistics.urgente.total,
                    iconData: Icons.hourglass_bottom_outlined,
                    iconColor: Colors.red.shade600,
                    backgroundIconColor: Colors.red.shade50,
                    change: statistics.urgente.lastMonth,
                    onPressed: () {
                      _onPressed(context, const DeviceQuery(hasUrgency: true));
                    },
                  ),
                  DataStatisticCardWidget(
                    title: 'Novo',
                    semanticsIdentifier: 'home.stats.new',
                    value: statistics.novo.total,
                    iconData: Icons.new_releases_outlined,
                    iconColor: Colors.green,
                    backgroundIconColor: Colors.green.shade50,
                    change: statistics.novo.lastMonth,
                    onPressed: () {
                      _onPressed(
                        context,
                        const DeviceQuery(status: [StatusEnum.newDevice]),
                      );
                    },
                  ),
                  DataStatisticCardWidget(
                    title: 'Em Andamento',
                    semanticsIdentifier: 'home.stats.inProgress',
                    value: statistics.emAndamento.total,
                    iconData: Icons.watch_later_outlined,
                    iconColor: Colors.blue.shade600,
                    backgroundIconColor: Colors.blue.shade50,
                    change: statistics.emAndamento.lastMonth,
                    onPressed: () {
                      _onPressed(
                        context,
                        const DeviceQuery(status: [StatusEnum.inProgress]),
                      );
                    },
                  ),
                  DataStatisticCardWidget(
                    title: 'Aguardando aprovação',
                    semanticsIdentifier: 'home.stats.waiting',
                    value: statistics.aguardando.total,
                    iconData: Icons.watch_later_outlined,
                    iconColor: Colors.yellow.shade800,
                    backgroundIconColor: Colors.yellow.shade50,
                    change: statistics.aguardando.lastMonth,
                    onPressed: () {
                      _onPressed(
                        context,
                        const DeviceQuery(status: [StatusEnum.waitingApproval]),
                      );
                    },
                  ),
                  DataStatisticCardWidget(
                    title: 'Prontos para entrega',
                    semanticsIdentifier: 'home.stats.ready',
                    value: statistics.pronto.total,
                    iconData: Icons.unarchive_outlined,
                    iconColor: Colors.green,
                    backgroundIconColor: Colors.green.shade50,
                    change: statistics.pronto.lastMonth,
                    onPressed: () {
                      _onPressed(
                        context,
                        const DeviceQuery(status: [StatusEnum.ready]),
                      );
                    },
                  ),
                  DataStatisticCardWidget(
                    title: 'Entregues',
                    semanticsIdentifier: 'home.stats.delivered',
                    value: statistics.entregue.total,
                    iconData: Icons.local_shipping_outlined,
                    iconColor: Colors.green,
                    backgroundIconColor: Colors.green.shade50,
                    change: statistics.entregue.lastMonth,
                    onPressed: () {
                      _onPressed(
                        context,
                        const DeviceQuery(status: [StatusEnum.delivered]),
                      );
                    },
                  ),
                  DataStatisticCardWidget(
                    title: 'Descartados',
                    semanticsIdentifier: 'home.stats.disposed',
                    value: statistics.descartado.total,
                    iconData: Icons.delete_outline,
                    iconColor: Colors.red,
                    backgroundIconColor: Colors.red.shade50,
                    change: statistics.descartado.lastMonth,
                    onPressed: () {
                      _onPressed(
                        context,
                        const DeviceQuery(status: [StatusEnum.disposed]),
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
