import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/service_orders_list_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/widgets/orders_list_filter_panel.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/widgets/orders_list_search_variations.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/orders_list/widgets/service_order_list_card.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';

import 'package:flutter_workshop_front/pages/prototypes/onda2/shared/widgets/ws_prototype_search_bar.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/shared/widgets/ws_prototype_sort_pills.dart';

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

  final TextEditingController _searchController = TextEditingController();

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
    _allOrders = buildServiceOrdersListMock();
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
    _searchController.dispose();
    super.dispose();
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
    setState(() {
      _onlyOpen = enabled;
      if (enabled) {
        _selectedStatuses = {...OrdersListFilterState.openStatuses};
      } else {
        _selectedStatuses = {};
      }
    });
  }

  void _toggleStatus(StatusEnum status) {
    setState(() {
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
    setState(() {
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
    setState(() {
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
    setState(() {
      _initialEntryDate = start;
      _finalEntryDate = end;
    });
  }

  void _clearFilters() {
    setState(() {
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
    setState(() {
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
                            onOnlyUrgencyChanged: (v) =>
                                refresh(() => setState(() => _onlyUrgency = v)),
                            onOnlyRevisionChanged: (v) => refresh(
                              () => setState(() => _onlyRevision = v),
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
        Colors.indigo.shade50,
        Colors.indigo.shade200,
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

    final countLabel = filtered.isEmpty
        ? 'Nenhuma OS encontrada'
        : 'OS encontradas: ${filtered.length} de ${_allOrders.length}';

    return WsScaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Todos os Aparelhos',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 14),
                WsPrototypeSearchBar(
                  controller: _searchController,
                  hintText:
                      'Buscar por AP-XXXX, OS-XXXX, label, S/N, cliente, tipo ou modelo',
                  semanticsIdentifier: 'proto.ordersList.search',
                  badgeLabel: badgeLabel,
                  badgeBackgroundColor: badgeBg,
                  badgeBorderColor: badgeBorder,
                  badgeTextColor: badgeText,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  onClear: () => setState(() => _searchQuery = ''),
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
                            setState(() => _onlyUrgency = !_onlyUrgency),
                        onToggleRevision: () =>
                            setState(() => _onlyRevision = !_onlyRevision),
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
                          color: Colors.grey.shade800,
                        ),
                      ),
                      WsPrototypeSortPills<_OrdersListSortField>(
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
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            return ServiceOrderListCard(
                              order: filtered[index],
                              onTap: () =>
                                  WsNavigator.pushOnda2OrderDetails(context),
                            );
                          },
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
