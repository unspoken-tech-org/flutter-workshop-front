import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_controller.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_sort_pills.dart';
import 'package:flutter_workshop_front/widgets/service_order/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/infinite_scroll_listener.dart';
import 'package:flutter_workshop_front/widgets/ws_search_bar_widget.dart';
import 'package:provider/provider.dart';

class ServiceOrdersListPage extends StatefulWidget {
  static const String route = 'service_orders_list';

  const ServiceOrdersListPage({
    super.key,
    this.initialQuery = const ServiceOrderQuery(size: 12),
  });

  final ServiceOrderQuery initialQuery;

  @override
  State<ServiceOrdersListPage> createState() => _ServiceOrdersListPageState();
}

class _ServiceOrdersListPageState extends State<ServiceOrdersListPage> {
  late final ServiceOrdersListController _controller;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = ServiceOrdersListController(
      serviceOrderRepository: context.read<ServiceOrderRepository>(),
      initialQuery: widget.initialQuery,
    );
    unawaited(_controller.loadInitial());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<ServiceOrdersListController>(
        child: WsScaffold(
          child: Consumer<ServiceOrdersListController>(
            builder: (context, controller, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: WsSpacing.md,
                      children: [
                        WsPageHeader(
                          title: 'Ordens de serviço',
                          subtitle:
                              'Busque por OS, aparelho, cliente ou número de série',
                          action: Semantics(
                            identifier: 'ordersList.newOrderButton',
                            button: true,
                            child: FilledButton.icon(
                              onPressed: () =>
                                  WsNavigator.pushNewServiceOrder(context),
                              icon: const Icon(Icons.add),
                              label: const Text('Nova OS'),
                            ),
                          ),
                        ),
                        WsSearchBarWidget(
                          semanticsIdentifier: 'ordersList.searchField',
                          labelText:
                              'Buscar por OS-1234, AP-501, cliente, modelo ou série...',
                          onChanged: (v) =>
                              unawaited(controller.updateSearch(v)),
                          onClear: () => unawaited(controller.updateSearch('')),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (final status in StatusEnum.selectableValues)
                              FilterChip(
                                label: Text(status.displayName),
                                selected: controller.query.status.contains(
                                  status,
                                ),
                                onSelected: (_) =>
                                    controller.toggleStatus(status),
                              ),
                            FilterChip(
                              label: const Text('Urgente'),
                              selected: controller.query.urgency == true,
                              onSelected: (v) =>
                                  controller.setUrgency(v ? true : null),
                            ),
                            FilterChip(
                              label: const Text('Revisão'),
                              selected: controller.query.revision == true,
                              onSelected: (v) =>
                                  controller.setRevision(v ? true : null),
                            ),
                            if (controller.query.status.isNotEmpty ||
                                controller.query.urgency != null ||
                                controller.query.revision != null)
                              TextButton(
                                onPressed: controller.clearFilters,
                                child: const Text('Limpar filtros'),
                              ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${controller.totalElements} OS encontradas',
                              style: WsTextStyles.caption.copyWith(
                                color: WsColors.textSecondary,
                              ),
                            ),
                            WsSortPills<ServiceOrderSortField>(
                              options: const [
                                WsSortPillOption(
                                  value: ServiceOrderSortField.entryDate,
                                  label: 'Entrada',
                                  semanticsIdentifier:
                                      'ordersList.sort.entryDate',
                                ),
                                WsSortPillOption(
                                  value: ServiceOrderSortField.id,
                                  label: 'Número',
                                  semanticsIdentifier: 'ordersList.sort.id',
                                ),
                                WsSortPillOption(
                                  value: ServiceOrderSortField.status,
                                  label: 'Status',
                                  semanticsIdentifier: 'ordersList.sort.status',
                                ),
                              ],
                              selectedValue: controller.sortField,
                              ascending: !controller.sortDesc,
                              onSelect: (f) =>
                                  unawaited(controller.toggleSort(f)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: controller.isLoadingInitial
                        ? const Center(child: CircularProgressIndicator())
                        : controller.items.isEmpty
                        ? const EmptyListWidget(
                            message: 'Nenhuma ordem de serviço encontrada.',
                          )
                        : InfiniteScrollListener(
                            scrollController: _scrollController,
                            hasMore: controller.hasMore,
                            isLoading: controller.isLoadingInitial,
                            isLoadingMore: controller.isLoadingMore,
                            loadMoreFailed: controller.loadMoreFailed,
                            onLoadMore: () => unawaited(controller.loadMore()),
                            child: ListView.separated(
                              controller: _scrollController,
                              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                              itemCount: controller.items.length + 1,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                if (index == controller.items.length) {
                                  if (controller.loadMoreFailed) {
                                    return LoadMoreErrorFooter(
                                      message:
                                          'Não foi possível carregar mais OS.',
                                      onRetry: () =>
                                          unawaited(controller.retryLoadMore()),
                                    );
                                  }
                                  if (controller.isLoadingMore) {
                                    return const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Center(
                                      child: Text(
                                        'Fim da lista · ${controller.totalElements} OS',
                                        style: WsTextStyles.caption.copyWith(
                                          color: WsColors.textMuted,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                final order = controller.items[index];
                                return OrderStatusStripeCard.fromSummary(
                                  order: order,
                                  semanticsId: 'ordersList.card.${order.id}',
                                  onTap: () =>
                                      WsNavigator.pushServiceOrderDetails(
                                        context,
                                        order.id,
                                      ),
                                );
                              },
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
