import 'dart:async';

import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/widgets/orders_list_filter_panel.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/widgets/orders_list_search_variations.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/cards_catalog/order_status_stripe_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/widgets/onda2_prototype_scaffold.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/infinite_scroll_listener.dart';

import 'package:flutter_workshop_front/widgets/ws_search_bar_widget.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_sort_pills.dart';

enum _OrdersListSortField { entryDate, customerName, status }

class ServiceOrdersListPrototypePage extends StatefulWidget {
  static const String route = 'proto_orders_list';

  final bool initialOnlyOpen;
  final bool initialHasRevision;
  final bool initialHasUrgency;
  final StatusEnum? initialStatus;

  const ServiceOrdersListPrototypePage({
    super.key,
    this.initialOnlyOpen = false,
    this.initialHasRevision = false,
    this.initialHasUrgency = false,
    this.initialStatus,
  });

  @override
  State<ServiceOrdersListPrototypePage> createState() =>
      _ServiceOrdersListPrototypePageState();
}

class _ServiceOrdersListPrototypePageState
    extends State<ServiceOrdersListPrototypePage> {
  static const List<WsSortPillOption<_OrdersListSortField>> _sortOptions = [
    WsSortPillOption(
      value: _OrdersListSortField.entryDate,
      label: 'Entrada',
      semanticsIdentifier: 'proto.ordersList.sortPill.entryDate',
    ),
    WsSortPillOption(
      value: _OrdersListSortField.customerName,
      label: 'Cliente',
      semanticsIdentifier: 'proto.ordersList.sortPill.customerName',
    ),
    WsSortPillOption(
      value: _OrdersListSortField.status,
      label: 'Status',
      semanticsIdentifier: 'proto.ordersList.sortPill.status',
    ),
  ];

  /// Tamanho da página simulada; a API devolverá a listagem paginada.
  static const int _pageSize = 12;
  static const Duration _loadMoreDelay = Duration(milliseconds: 600);

  final ScrollController _scrollController = ScrollController();
  int _visibleCount = _pageSize;
  bool _isLoadingMore = false;
  Timer? _loadMoreTimer;

  late final List<ServiceOrderListItemMock> _allOrders;
  late final List<String> _availableTypes;
  late final List<String> _availableBrands;

  _OrdersListSortField _sortField = _OrdersListSortField.entryDate;
  bool _sortAscending = false;

  String _searchQuery = '';
  bool _onlyOpen = false;
  bool _onlyRevision = false;
  bool _onlyUrgency = false;
  Set<StatusEnum> _selectedStatuses = {};
  Set<String> _selectedTypes = {};
  Set<String> _selectedBrands = {};
  DateTime? _initialEntryDate;
  DateTime? _finalEntryDate;

  @override
  void initState() {
    super.initState();
    _allOrders = buildServiceOrdersListPagedMock();
    _availableTypes = _allOrders.map((o) => o.type).toSet().toList()..sort();
    _availableBrands = _allOrders.map((o) => o.brand).toSet().toList()..sort();

    _onlyOpen = widget.initialOnlyOpen;
    _onlyRevision = widget.initialHasRevision;
    _onlyUrgency = widget.initialHasUrgency;

    if (widget.initialStatus != null) {
      _selectedStatuses = {widget.initialStatus!};
    } else if (_onlyOpen) {
      _selectedStatuses = {...OrdersListFilterState.openStatuses};
    }
  }

  @override
  void dispose() {
    _loadMoreTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  /// Aplica uma mudança de busca, filtro ou ordenação e volta para a
  /// primeira página, como uma nova consulta à API faria.
  void _updateQuery(VoidCallback change) {
    _loadMoreTimer?.cancel();
    setState(() {
      change();
      _visibleCount = _pageSize;
      _isLoadingMore = false;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _loadMore() {
    if (_isLoadingMore) return;
    setState(() => _isLoadingMore = true);
    _loadMoreTimer = Timer(_loadMoreDelay, () {
      if (!mounted) return;
      setState(() {
        _visibleCount += _pageSize;
        _isLoadingMore = false;
      });
    });
  }

  OrdersListFilterState get _filterState => OrdersListFilterState(
    onlyOpen: _onlyOpen,
    onlyRevision: _onlyRevision,
    onlyUrgency: _onlyUrgency,
    selectedStatuses: _selectedStatuses,
    selectedTypes: _selectedTypes,
    selectedBrands: _selectedBrands,
    initialEntryDate: _initialEntryDate,
    finalEntryDate: _finalEntryDate,
  );

  void _toggleOnlyOpen(bool enabled) {
    _updateQuery(() {
      _onlyOpen = enabled;
      if (enabled) {
        _selectedStatuses = {...OrdersListFilterState.openStatuses};
      } else {
        _selectedStatuses = {};
      }
    });
  }

  void _toggleStatus(StatusEnum status) {
    _updateQuery(() {
      final updated = {..._selectedStatuses};
      if (updated.contains(status)) {
        updated.remove(status);
      } else {
        updated.add(status);
      }
      _selectedStatuses = updated;
      _onlyOpen =
          updated.length == OrdersListFilterState.openStatuses.length &&
          updated.containsAll(OrdersListFilterState.openStatuses);
    });
  }

  void _toggleType(String type) {
    _updateQuery(() {
      final updated = {..._selectedTypes};
      if (updated.contains(type)) {
        updated.remove(type);
      } else {
        updated.add(type);
      }
      _selectedTypes = updated;
    });
  }

  void _toggleBrand(String brand) {
    _updateQuery(() {
      final updated = {..._selectedBrands};
      if (updated.contains(brand)) {
        updated.remove(brand);
      } else {
        updated.add(brand);
      }
      _selectedBrands = updated;
    });
  }

  void _setDateRange(DateTime? start, DateTime? end) {
    _updateQuery(() {
      _initialEntryDate = start;
      _finalEntryDate = end;
    });
  }

  void _clearFilters() {
    _updateQuery(() {
      _onlyOpen = false;
      _onlyRevision = false;
      _onlyUrgency = false;
      _selectedStatuses = {};
      _selectedTypes = {};
      _selectedBrands = {};
      _initialEntryDate = null;
      _finalEntryDate = null;
    });
  }

  void _onSortSelected(_OrdersListSortField field) {
    _updateQuery(() {
      if (_sortField == field) {
        _sortAscending = !_sortAscending;
      } else {
        _sortField = field;
        _sortAscending = field != _OrdersListSortField.entryDate;
      }
    });
  }

  List<ServiceOrderListItemMock> _applyFilters(
    ParsedOrderSearchToken parsedToken,
  ) {
    final result = _allOrders.where((order) {
      if (_onlyRevision && !order.hasRevision) return false;
      if (_onlyUrgency && !order.hasUrgency) return false;
      if (_selectedStatuses.isNotEmpty &&
          !_selectedStatuses.contains(order.status)) {
        return false;
      }
      if (_selectedTypes.isNotEmpty && !_selectedTypes.contains(order.type)) {
        return false;
      }
      if (_selectedBrands.isNotEmpty &&
          !_selectedBrands.contains(order.brand)) {
        return false;
      }
      if (_initialEntryDate != null &&
          order.entryDate.isBefore(_initialEntryDate!)) {
        return false;
      }
      if (_finalEntryDate != null &&
          order.entryDate.isAfter(
            _finalEntryDate!.add(const Duration(days: 1)),
          )) {
        return false;
      }

      switch (parsedToken.kind) {
        case OrderSearchTokenKind.none:
          return true;
        case OrderSearchTokenKind.physicalDevice:
          return order.deviceCode == parsedToken.numericId;
        case OrderSearchTokenKind.serviceOrder:
          return order.orderNumber == parsedToken.numericId;
        case OrderSearchTokenKind.general:
          final q = parsedToken.normalizedLabel.toLowerCase();
          return order.customerName.toLowerCase().contains(q) ||
              order.type.toLowerCase().contains(q) ||
              order.brand.toLowerCase().contains(q) ||
              order.model.toLowerCase().contains(q) ||
              (order.label?.toLowerCase().contains(q) ?? false) ||
              (order.serialNumber?.toLowerCase().contains(q) ?? false) ||
              order.formattedDeviceCode.toLowerCase().contains(q) ||
              order.formattedOrderCode.toLowerCase().contains(q);
      }
    }).toList();

    result.sort((a, b) {
      final cmp = switch (_sortField) {
        _OrdersListSortField.entryDate => a.entryDate.compareTo(b.entryDate),
        _OrdersListSortField.customerName => a.customerName.compareTo(
          b.customerName,
        ),
        _OrdersListSortField.status => a.status.displayName.compareTo(
          b.status.displayName,
        ),
      };
      return _sortAscending ? cmp : -cmp;
    });

    return result;
  }

  Future<void> _openSideSheetFilters() async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Filtros avançados',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, __) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            elevation: 12,
            color: WsColors.surface,
            child: SizedBox(
              width: 380,
              height: double.infinity,
              child: SafeArea(
                child: StatefulBuilder(
                  builder: (context, setModalState) {
                    void refresh(VoidCallback fn) {
                      fn();
                      setModalState(() {});
                    }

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
                                style: WsTextStyles.h3.copyWith(
                                  color: WsColors.dark,
                                ),
                              ),
                              Semantics(
                                identifier: 'proto.ordersList.sideSheet.close',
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
                            availableTypes: _availableTypes,
                            availableBrands: _availableBrands,
                            onOnlyOpenChanged: (v) =>
                                refresh(() => _toggleOnlyOpen(v)),
                            onOnlyUrgencyChanged: (v) => refresh(
                              () => _updateQuery(() => _onlyUrgency = v),
                            ),
                            onOnlyRevisionChanged: (v) => refresh(
                              () => _updateQuery(() => _onlyRevision = v),
                            ),
                            onStatusToggled: (s) =>
                                refresh(() => _toggleStatus(s)),
                            onTypeToggled: (t) => refresh(() => _toggleType(t)),
                            onBrandToggled: (b) =>
                                refresh(() => _toggleBrand(b)),
                            onDateRangeChanged: (s, e) =>
                                refresh(() => _setDateRange(s, e)),
                            onClearFilters: () => refresh(_clearFilters),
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
      transitionBuilder: (_, animation, __, child) {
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
      _ => (null, null, null, null),
    };
  }

  @override
  Widget build(BuildContext context) {
    final parsedToken = ParsedOrderSearchToken.parse(_searchQuery);
    final filtered = _applyFilters(parsedToken);
    final state = _filterState;

    final openCount = _allOrders.where((o) => !o.status.isClosed).length;
    final urgencyCount = _allOrders.where((o) => o.hasUrgency).length;
    final revisionCount = _allOrders.where((o) => o.hasRevision).length;
    final (badgeLabel, badgeBg, badgeBorder, badgeText) = _searchBadgeProps(
      parsedToken,
    );

    final visible = filtered.take(_visibleCount).toList();
    final hasMore = visible.length < filtered.length;

    final countLabel = filtered.isEmpty
        ? 'Nenhuma OS encontrada'
        : 'OS encontradas: ${filtered.length} de ${_allOrders.length}';

    return Onda2PrototypeScaffold(
      backgroundColor: WsColors.surfaceSubtle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const WsPageHeader(
                  title: 'Ordens de serviço',
                  subtitle:
                      'Busque por OS, aparelho, cliente ou número de série',
                ),
                const SizedBox(height: 14),
                WsSearchBarWidget(
                  labelText:
                      'Buscar por AP-XXXX, OS-XXXX, label, S/N, cliente, tipo ou modelo',
                  semanticsIdentifier: 'proto.ordersList.search',
                  badgeLabel: badgeLabel,
                  badgeBackgroundColor: badgeBg ?? WsColors.primaryTint,
                  badgeBorderColor: badgeBorder ?? WsColors.primaryBorder,
                  badgeTextColor: badgeText ?? WsColors.primaryDark,
                  onChanged: (value) =>
                      _updateQuery(() => _searchQuery = value),
                  onClear: () => _updateQuery(() => _searchQuery = ''),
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
                        openCount: openCount,
                        urgencyCount: urgencyCount,
                        revisionCount: revisionCount,
                        onToggleOnlyOpen: () =>
                            _toggleOnlyOpen(!state.isOpenPresetActive),
                        onToggleUrgency: () =>
                            _updateQuery(() => _onlyUrgency = !_onlyUrgency),
                        onToggleRevision: () =>
                            _updateQuery(() => _onlyRevision = !_onlyRevision),
                      ),
                      Semantics(
                        identifier: 'proto.ordersList.advancedButton',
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
                        style: WsTextStyles.body2.copyWith(
                          fontWeight: FontWeight.w600,
                          color: WsColors.textPrimary,
                        ),
                      ),
                      WsSortPills<_OrdersListSortField>(
                        options: _sortOptions,
                        selectedValue: _sortField,
                        ascending: _sortAscending,
                        onSelect: _onSortSelected,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SelectedFiltersStrip(
                  state: state,
                  onRemoveType: _toggleType,
                  onRemoveBrand: _toggleBrand,
                  onRemoveStatus: _toggleStatus,
                  onClearDates: () => _setDateRange(null, null),
                  onClearAll: _clearFilters,
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: EmptyListWidget(
                            message: 'Nenhuma ordem de serviço encontrada',
                          ),
                        )
                      : InfiniteScrollListener(
                          scrollController: _scrollController,
                          hasMore: hasMore,
                          isLoading: false,
                          isLoadingMore: _isLoadingMore,
                          loadMoreFailed: false,
                          onLoadMore: _loadMore,
                          child: ListView.separated(
                            controller: _scrollController,
                            itemCount: visible.length + 1,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              if (index == visible.length) {
                                return hasMore
                                    ? const _OrdersListLoadingMoreFooter()
                                    : _OrdersListEndFooter(
                                        total: filtered.length,
                                      );
                              }
                              final order = visible[index];
                              return OrderStatusStripeCard.fromListItem(
                                order: order,
                                semanticsId:
                                    'proto.ordersList.card.${order.orderNumber}',
                                onTap: () =>
                                    WsNavigator.pushOnda2OrderDetails(context),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrdersListLoadingMoreFooter extends StatelessWidget {
  const _OrdersListLoadingMoreFooter();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'proto.ordersList.loadingMore',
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
}

class _OrdersListEndFooter extends StatelessWidget {
  final int total;

  const _OrdersListEndFooter({required this.total});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'proto.ordersList.endOfList',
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
