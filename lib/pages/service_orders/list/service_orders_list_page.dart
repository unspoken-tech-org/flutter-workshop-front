import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/core/search/order_search_token.dart';
import 'package:flutter_workshop_front/models/device_brand/device_brand_model.dart';
import 'package:flutter_workshop_front/models/device_type.dart/device_type_model.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_filter_panel.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_quick_filters_bar.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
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

class _ServiceOrdersListPageState extends State<ServiceOrdersListPage>
    with RefreshOnReturn<ServiceOrdersListPage> {
  static const List<WsSortPillOption<ServiceOrderSortField>> _sortOptions = [
    WsSortPillOption(
      value: ServiceOrderSortField.entryDate,
      label: 'Entrada',
      semanticsIdentifier: 'ordersList.sortPill.entryDate',
    ),
    WsSortPillOption(
      value: ServiceOrderSortField.customerName,
      label: 'Cliente',
      semanticsIdentifier: 'ordersList.sortPill.customerName',
    ),
    WsSortPillOption(
      value: ServiceOrderSortField.status,
      label: 'Status',
      semanticsIdentifier: 'ordersList.sortPill.status',
    ),
  ];

  late final ServiceOrdersListController _controller;
  late final CatalogRepository _catalog;
  final _scrollController = ScrollController();
  String _searchText = '';
  List<DeviceType> _types = const [];
  List<DeviceBrand> _brands = const [];

  @override
  void initState() {
    super.initState();
    _catalog = context.read<CatalogRepository>();
    _controller = ServiceOrdersListController(
      serviceOrderRepository: context.read<ServiceOrderRepository>(),
      initialQuery: widget.initialQuery,
    );
    unawaited(_controller.loadInitial());
    unawaited(_loadCatalog());
  }

  Future<void> _loadCatalog() async {
    final types = await _catalog.getAllDeviceTypes();
    final brands = await _catalog.getAllDeviceBrands();
    if (!mounted) return;
    setState(() {
      if (types case Ok(:final value)) {
        _types = [...value]..sort((a, b) => a.typeName.compareTo(b.typeName));
      }
      if (brands case Ok(:final value)) {
        _brands = [...value]..sort((a, b) => a.brand.compareTo(b.brand));
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Future<void> refreshOnReturn() => _controller.refresh();

  ServiceOrderQuery get _query => _controller.query;

  String _typeName(int id) =>
      _types.where((t) => t.idType == id).firstOrNull?.typeName ?? '#$id';

  String _brandName(int id) =>
      _brands.where((b) => b.idBrand == id).firstOrNull?.brand ?? '#$id';

  bool _isOpenPreset(List<StatusEnum> statuses) =>
      statuses.length == OrdersListFilterState.openStatuses.length &&
      statuses.toSet().containsAll(OrdersListFilterState.openStatuses);

  OrdersListFilterState get _filterState => OrdersListFilterState(
    onlyOpen: _isOpenPreset(_query.status),
    onlyRevision: _query.revision == true,
    onlyUrgency: _query.urgency == true,
    selectedStatuses: _query.status.toSet(),
    selectedTypes: _query.deviceTypes.map(_typeName).toSet(),
    selectedBrands: _query.deviceBrands.map(_brandName).toSet(),
    initialEntryDate: _query.initialEntryDate,
    finalEntryDate: _query.finalEntryDate,
    alert: _query.alert,
  );

  void _apply(ServiceOrderQuery next) {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    unawaited(_controller.applyFilters(next));
  }

  void _toggleOnlyOpen(bool enabled) => _apply(
    _query.copyWith(
      status: enabled ? [...OrdersListFilterState.openStatuses] : const [],
    ),
  );

  void _toggleStatus(StatusEnum status) {
    final next = [..._query.status];
    next.contains(status) ? next.remove(status) : next.add(status);
    _apply(_query.copyWith(status: next));
  }

  void _toggleUrgency(bool enabled) => _apply(
    _query.copyWith(urgency: enabled ? true : null, clearUrgency: !enabled),
  );

  void _toggleRevision(bool enabled) => _apply(
    _query.copyWith(revision: enabled ? true : null, clearRevision: !enabled),
  );

  List<int> _toggled(List<int> ids, int id) =>
      ids.contains(id) ? (ids.where((e) => e != id).toList()) : [...ids, id];

  void _toggleTypeByName(String name) {
    final type = _types.where((t) => t.typeName == name).firstOrNull;
    final id =
        type?.idType ??
        _query.deviceTypes.where((e) => _typeName(e) == name).firstOrNull;
    if (id == null) return;
    _apply(_query.copyWith(deviceTypes: _toggled(_query.deviceTypes, id)));
  }

  void _toggleBrandByName(String name) {
    final brand = _brands.where((b) => b.brand == name).firstOrNull;
    final id =
        brand?.idBrand ??
        _query.deviceBrands.where((e) => _brandName(e) == name).firstOrNull;
    if (id == null) return;
    _apply(_query.copyWith(deviceBrands: _toggled(_query.deviceBrands, id)));
  }

  void _setDateRange(DateTime? start, DateTime? end) => _apply(
    _query.copyWith(
      initialEntryDate: start,
      clearInitialEntryDate: start == null,
      finalEntryDate: end,
      clearFinalEntryDate: end == null,
    ),
  );

  void _clearFilters() {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    unawaited(_controller.clearFilters());
  }

  void _clearAlert() => _apply(_query.copyWith(alert: null, clearAlert: true));

  void _onSearchChanged(String value) {
    setState(() => _searchText = value);
    unawaited(_controller.updateSearch(value));
  }

  Future<void> _openSideSheetFilters() async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Filtros avançados',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            elevation: 12,
            color: WsColors.surface,
            child: SizedBox(
              width: 380,
              height: double.infinity,
              child: SafeArea(
                child: ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Filtros Avançados',
                                overflow: TextOverflow.ellipsis,
                                style: WsTextStyles.cardTitle.copyWith(
                                  color: WsColors.textPrimary,
                                ),
                              ),
                              Semantics(
                                identifier: 'ordersList.sideSheet.close',
                                child: IconButton(
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(),
                                  icon: const Icon(Icons.close),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          OrdersListFiltersBody(
                            state: _filterState,
                            availableTypes: [
                              for (final t in _types) t.typeName,
                            ],
                            availableBrands: [for (final b in _brands) b.brand],
                            onOnlyOpenChanged: _toggleOnlyOpen,
                            onOnlyUrgencyChanged: _toggleUrgency,
                            onOnlyRevisionChanged: _toggleRevision,
                            onStatusToggled: _toggleStatus,
                            onTypeToggled: _toggleTypeByName,
                            onBrandToggled: _toggleBrandByName,
                            onDateRangeChanged: _setDateRange,
                            onClearFilters: _clearFilters,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (_, animation, _, child) {
        final offset = Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut));
        return SlideTransition(position: offset, child: child);
      },
    );
  }

  (String?, Color?, Color?, Color?) _searchBadgeProps(
    ParsedOrderSearchToken token,
  ) {
    return switch (token.kind) {
      OrderSearchTokenKind.physicalDevice => (
        'Aparelho ${token.normalizedLabel}',
        WsColors.primaryTint,
        WsColors.primaryBorder,
        WsColors.primaryDark,
      ),
      OrderSearchTokenKind.serviceOrder => (
        token.normalizedLabel,
        Colors.teal.shade50,
        Colors.teal.shade200,
        Colors.teal.shade900,
      ),
      OrderSearchTokenKind.phone => (
        'Telefone ${token.normalizedLabel}',
        null,
        null,
        null,
      ),
      OrderSearchTokenKind.phoneOrCpf => ('Telefone ou CPF', null, null, null),
      OrderSearchTokenKind.cnpj => (
        'CNPJ ${token.normalizedLabel}',
        null,
        null,
        null,
      ),
      OrderSearchTokenKind.none ||
      OrderSearchTokenKind.general => (null, null, null, null),
    };
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<ServiceOrdersListController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          child: Consumer<ServiceOrdersListController>(
            builder: (context, controller, _) => _buildContent(controller),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(ServiceOrdersListController controller) {
    final state = _filterState;
    final parsedToken = ParsedOrderSearchToken.parse(_searchText);
    final (badgeLabel, badgeBg, badgeBorder, badgeText) = _searchBadgeProps(
      parsedToken,
    );
    final items = controller.items;
    final countLabel = controller.isLoadingInitial
        ? 'Carregando...'
        : items.isEmpty
        ? 'Nenhuma OS encontrada'
        : 'OS encontradas: ${controller.totalElements}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WsPageHeader(
                title: 'Ordens de serviço',
                subtitle:
                    'Busque por OS, aparelho, cliente, documento ou telefone',
                action: Semantics(
                  identifier: 'ordersList.newOrderButton',
                  button: true,
                  child: FilledButton.icon(
                    onPressed: () => WsNavigator.pushNewServiceOrder(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Nova OS'),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              WsSearchBarWidget(
                labelText:
                    'Buscar por AP/OS, cliente, CPF/CNPJ, telefone, tipo ou marca',
                semanticsIdentifier: 'ordersList.search',
                badgeLabel: badgeLabel,
                badgeBackgroundColor: badgeBg ?? WsColors.primaryTint,
                badgeBorderColor: badgeBorder ?? WsColors.primaryBorder,
                badgeTextColor: badgeText ?? WsColors.primaryDark,
                onChanged: _onSearchChanged,
                onClear: () => _onSearchChanged(''),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OrdersListQuickFiltersBar(
                      onlyOpenActive: state.isOpenPresetActive,
                      onlyUrgencyActive: state.onlyUrgency,
                      onlyRevisionActive: state.onlyRevision,
                      onToggleOnlyOpen: () =>
                          _toggleOnlyOpen(!state.isOpenPresetActive),
                      onToggleUrgency: () => _toggleUrgency(!state.onlyUrgency),
                      onToggleRevision: () =>
                          _toggleRevision(!state.onlyRevision),
                    ),
                    Semantics(
                      identifier: 'ordersList.advancedButton',
                      child: OutlinedButton.icon(
                        onPressed: _openSideSheetFilters,
                        icon: const Icon(Icons.tune, size: 18),
                        label: Text(
                          state.filtersApplied > 0
                              ? 'Filtros avançados (${state.filtersApplied})'
                              : 'Filtros avançados',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      countLabel,
                      style: WsTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: WsColors.textPrimary,
                      ),
                    ),
                    WsSortPills<ServiceOrderSortField>(
                      options: _sortOptions,
                      selectedValue: controller.sortField,
                      ascending: !controller.sortDesc,
                      onSelect: (f) => unawaited(controller.toggleSort(f)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SelectedFiltersStrip(
                state: state,
                onRemoveType: _toggleTypeByName,
                onRemoveBrand: _toggleBrandByName,
                onRemoveStatus: _toggleStatus,
                onRemoveAlert: _clearAlert,
                onClearDates: () => _setDateRange(null, null),
                onClearAll: _clearFilters,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: controller.isLoadingInitial
                    ? const Center(child: CircularProgressIndicator())
                    : items.isEmpty
                    ? const Center(
                        child: EmptyListWidget(
                          message: 'Nenhuma ordem de serviço encontrada',
                        ),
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
                          itemCount: items.length + 1,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            if (index == items.length) {
                              return _OrdersListFooter(controller: controller);
                            }
                            final order = items[index];
                            return OrderStatusStripeCard.fromSummary(
                              order: order,
                              semanticsId: 'ordersList.card.${order.id}',
                              onTap: () => WsNavigator.pushServiceOrderDetails(
                                context,
                                order.id,
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrdersListFooter extends StatelessWidget {
  const _OrdersListFooter({required this.controller});

  final ServiceOrdersListController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.loadMoreFailed) {
      return LoadMoreErrorFooter(
        message: 'Não foi possível carregar mais OS.',
        onRetry: () => unawaited(controller.retryLoadMore()),
      );
    }
    if (controller.hasMore) {
      return Semantics(
        identifier: 'ordersList.loadingMore',
        label: 'Carregando mais ordens de serviço',
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ),
        ),
      );
    }
    final total = controller.totalElements;
    return Semantics(
      identifier: 'ordersList.endOfList',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            total == 1 ? 'Fim da lista · 1 OS' : 'Fim da lista · $total OS',
            style: WsTextStyles.caption.copyWith(color: WsColors.textMuted),
          ),
        ),
      ),
    );
  }
}
