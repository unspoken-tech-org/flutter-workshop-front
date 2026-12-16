import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/device_brand/device_brand_model.dart';
import 'package:flutter_workshop_front/models/device_type.dart/device_type_model.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/service_orders_list_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_controls.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_filter_panel.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/qr_scanner_page.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_fab.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_sort_pills.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_state_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/service_order/ws_order_card.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/infinite_scroll_listener.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

const _title = 'Ordens de serviço';
const _subtitle = 'Busque por OS, aparelho, cliente, documento ou telefone';
const _sectionGap = 20.0;
const _gridGap = WsSpacing.lg;

const List<WsSortPillOption<ServiceOrderSortField>> _sortOptions = [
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

String _countLabel(
  ServiceOrdersListController controller, {
  required bool compact,
}) {
  if (controller.isLoadingInitial) return 'Carregando...';
  final empty = controller.items.isEmpty;
  if (compact) return empty ? '0 OS' : '${controller.totalElements} OS';
  return empty
      ? 'Nenhuma OS encontrada'
      : 'OS encontradas: ${controller.totalElements}';
}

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
  /// Mesma fronteira do `WsScaffold`. Usa a largura da tela, não a do
  /// conteúdo: a barra lateral do desktop reduz o conteúdo e não pode ativar
  /// o modo compacto por engano.
  static const double _compactBreakpoint = 800;

  /// Preserva texto e foco da busca ao trocar entre o layout largo e o compacto.
  final _searchKey = GlobalKey();
  final _searchFocus = FocusNode();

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
    _searchFocus.dispose();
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
    initialDepartureDate: _query.initialDepartureDate,
    finalDepartureDate: _query.finalDepartureDate,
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
      barrierColor: WsColors.textPrimary.withValues(alpha: 0.3),
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (dialogContext, _, _) {
        return Align(
          alignment: Alignment.centerRight,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 384),
            child: Material(
              color: WsColors.surface,
              child: Container(
                width: 384,
                height: double.infinity,
                decoration: const BoxDecoration(
                  border: Border(left: BorderSide(color: WsColors.border)),
                ),
                child: SafeArea(
                  child: ListenableBuilder(
                    listenable: _controller,
                    builder: (context, _) {
                      return OrdersListFiltersSheet(
                        state: _filterState,
                        availableTypes: [for (final t in _types) t.typeName],
                        availableBrands: [for (final b in _brands) b.brand],
                        onClose: () => Navigator.of(dialogContext).pop(),
                        onClearFilters: _clearFilters,
                        onOnlyOpenChanged: _toggleOnlyOpen,
                        onOnlyUrgencyChanged: _toggleUrgency,
                        onOnlyRevisionChanged: _toggleRevision,
                        onStatusToggled: _toggleStatus,
                        onTypeToggled: _toggleTypeByName,
                        onBrandToggled: _toggleBrandByName,
                        onDateRangeChanged: _setDateRange,
                      );
                    },
                  ),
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

  Future<void> _openBottomSheetFilters() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: WsColors.surface,
      barrierColor: WsColors.textPrimary.withValues(alpha: 0.3),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(WsRadius.lg)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) {
        final media = MediaQuery.of(sheetContext);
        final available = media.size.height - media.viewInsets.bottom;
        final height = (available * 0.9).clamp(0.0, available);
        return Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: SizedBox(
            height: height,
            child: SafeArea(
              top: false,
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => OrdersListFiltersSheet(
                  state: _filterState,
                  availableTypes: [for (final t in _types) t.typeName],
                  availableBrands: [for (final b in _brands) b.brand],
                  bottomSheet: true,
                  onClose: () => Navigator.of(sheetContext).pop(),
                  onClearFilters: _clearFilters,
                  onOnlyOpenChanged: _toggleOnlyOpen,
                  onOnlyUrgencyChanged: _toggleUrgency,
                  onOnlyRevisionChanged: _toggleRevision,
                  onStatusToggled: _toggleStatus,
                  onTypeToggled: _toggleTypeByName,
                  onBrandToggled: _toggleBrandByName,
                  onDateRangeChanged: _setDateRange,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < _compactBreakpoint;
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<ServiceOrdersListController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          floatingActionButton: compact ? _newOrderFab() : null,
          floatingActionButtonLocation: compact
              ? FloatingActionButtonLocation.endFloat
              : null,
          child: Consumer<ServiceOrdersListController>(
            builder: (context, controller, _) => compact
                ? _buildCompactContent(controller)
                : _buildWideContent(controller),
          ),
        ),
      ),
    );
  }

  Widget _newOrderFab() => WsFab(
    semanticsIdentifier: 'ordersList.newOrderButton',
    tooltip: 'Nova OS',
    onPressed: _openNewOrder,
  );

  void _openNewOrder() => WsNavigator.pushNewServiceOrder(context);

  Future<void> _openQrScanner() async {
    final result = await WsNavigator.pushQrScanner(context);
    if (!mounted || result != QrScannerResult.manualSearch) return;
    _focusSearch();
  }

  /// "Buscar manualmente" no leitor: volta com o foco na busca.
  void _focusSearch() => _searchFocus.requestFocus();

  Widget _searchField({bool compact = false}) => OrdersListSearchField(
    key: _searchKey,
    focusNode: _searchFocus,
    query: _searchText,
    onChanged: _onSearchChanged,
    compact: compact,
  );

  Widget _filterRow({required bool compact}) => OrdersListFilterRow(
    state: _filterState,
    compact: compact,
    onToggleOnlyOpen: () => _toggleOnlyOpen(!_filterState.isOpenPresetActive),
    onToggleUrgency: () => _toggleUrgency(!_filterState.onlyUrgency),
    onToggleRevision: () => _toggleRevision(!_filterState.onlyRevision),
    onOpenAdvanced: compact ? _openBottomSheetFilters : _openSideSheetFilters,
  );

  Widget _countAndSort(
    ServiceOrdersListController controller, {
    required bool compact,
  }) => OrdersListCountAndSortRow(
    compact: compact,
    countLabel: _countLabel(controller, compact: compact),
    sortPills: WsSortPills<ServiceOrderSortField>(
      options: _sortOptions,
      selectedValue: controller.sortField,
      ascending: !controller.sortDesc,
      onSelect: (f) => unawaited(controller.toggleSort(f)),
      compact: compact,
    ),
  );

  Widget _selectedFilters() => SelectedFiltersStrip(
    state: _filterState,
    onRemoveType: _toggleTypeByName,
    onRemoveBrand: _toggleBrandByName,
    onRemoveStatus: _toggleStatus,
    onRemoveAlert: _clearAlert,
    onRemoveOnlyOpen: () => _toggleOnlyOpen(false),
    onRemoveUrgency: () => _toggleUrgency(false),
    onRemoveRevision: () => _toggleRevision(false),
    onClearDates: () => _setDateRange(null, null),
    onClearDepartureDates: () => _apply(
      _query.copyWith(
        clearInitialDepartureDate: true,
        clearFinalDepartureDate: true,
      ),
    ),
    onClearAll: _clearFilters,
  );

  /// Topo do card de busca e filtros, fixo ao rolar. Em repouso emenda com
  /// [_filtersCardBottom] num card só; ao rolar vira um card fechado.
  Widget _pinnedSearchCardTop() {
    return ColoredBox(
      color: WsColors.surfaceSubtle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          WsSpacing.xl,
          _sectionGap,
          WsSpacing.xl,
          0,
        ),
        child: ListenableBuilder(
          listenable: _scrollController,
          builder: (context, child) {
            // Na troca de layout o controller pode ter duas posições por um
            // quadro; `offset` só aceita uma.
            final scrolled = _scrollController.positions.any(
              (position) => position.hasPixels && position.pixels > 0,
            );
            const side = BorderSide(color: WsColors.border);
            const radius = Radius.circular(WsRadius.md);
            return DecoratedBox(
              decoration: BoxDecoration(
                color: WsColors.surface,
                borderRadius: BorderRadius.vertical(
                  top: radius,
                  bottom: scrolled ? radius : Radius.zero,
                ),
                border: Border(
                  top: side,
                  left: side,
                  right: side,
                  bottom: scrolled ? side : BorderSide.none,
                ),
              ),
              child: child,
            );
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              WsSpacing.lg + 1,
              WsSpacing.lg + 1,
              WsSpacing.lg + 1,
              14,
            ),
            child: _searchField(),
          ),
        ),
      ),
    );
  }

  Widget _filtersCardBottom() {
    const side = BorderSide(color: WsColors.border);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        WsSpacing.lg,
        0,
        WsSpacing.lg,
        WsSpacing.lg,
      ),
      decoration: const BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(WsRadius.md),
        ),
        border: Border(left: side, right: side, bottom: side),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _filterRow(compact: false),
          if (_filterState.hasActiveFilters) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, thickness: 1, color: WsColors.border),
            const SizedBox(height: 10),
            _selectedFilters(),
          ],
        ],
      ),
    );
  }

  Widget _buildWideContent(ServiceOrdersListController controller) {
    final items = controller.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _WideHeader(onNewOrder: _openNewOrder),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final contentWidth = math.min(
                constraints.maxWidth,
                WsSpacing.pageMaxWidth,
              );
              final columns = _gridColumns(contentWidth - WsSpacing.xl * 2);
              return InfiniteScrollListener(
                scrollController: _scrollController,
                hasMore: controller.hasMore && !controller.hasLoadError,
                isLoading: controller.isLoadingInitial,
                isLoadingMore: controller.isLoadingMore,
                loadMoreFailed: controller.loadMoreFailed,
                onLoadMore: () => unawaited(controller.loadMore()),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: WsSpacing.pageMaxWidth,
                    ),
                    child: CustomScrollView(
                      controller: _scrollController,
                      slivers: [
                        PinnedHeaderSliver(child: _pinnedSearchCardTop()),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: WsSpacing.xl,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: _filtersCardBottom(),
                          ),
                        ),
                        if (!controller.hasLoadError)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              WsSpacing.xl,
                              _sectionGap,
                              WsSpacing.xl,
                              0,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: _countAndSort(controller, compact: false),
                            ),
                          ),
                        if (controller.isLoadingInitial)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (controller.hasLoadError)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              WsSpacing.xl,
                              _sectionGap,
                              WsSpacing.xl,
                              WsSpacing.xl,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: _OrdersLoadErrorState(
                                onRetry: () =>
                                    unawaited(controller.loadInitial()),
                              ),
                            ),
                          )
                        else if (items.isEmpty)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: EmptyListWidget(
                                message: 'Nenhuma ordem de serviço encontrada',
                              ),
                            ),
                          )
                        else ...[
                          _buildWideGrid(items, columns),
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: WsSpacing.xl,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: _OrdersListFooter(controller: controller),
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
      ],
    );
  }

  int _gridColumns(double width) {
    if (width >= 1024) return 3;
    if (width >= 640) return 2;
    return 1;
  }

  Widget _buildWideGrid(List<ServiceOrderSummary> items, int columns) {
    final rowCount = (items.length / columns).ceil();
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        WsSpacing.xl,
        _sectionGap,
        WsSpacing.xl,
        0,
      ),
      sliver: SliverList.builder(
        itemCount: rowCount,
        itemBuilder: (context, rowIndex) {
          final start = rowIndex * columns;
          final children = <Widget>[];
          for (var col = 0; col < columns; col++) {
            if (col > 0) children.add(const SizedBox(width: _gridGap));
            final index = start + col;
            children.add(
              Expanded(
                child: index < items.length
                    ? _OrderGridCard(order: items[index])
                    : const SizedBox.shrink(),
              ),
            );
          }
          return Padding(
            padding: EdgeInsets.only(
              bottom: rowIndex == rowCount - 1 ? 0 : _gridGap,
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCompactContent(ServiceOrdersListController controller) {
    final hasActiveFilters = _filterState.hasActiveFilters;
    return InfiniteScrollListener(
      scrollController: _scrollController,
      hasMore: controller.hasMore && !controller.hasLoadError,
      isLoading: controller.isLoadingInitial,
      isLoadingMore: controller.isLoadingMore,
      loadMoreFailed: controller.loadMoreFailed,
      onLoadMore: () => unawaited(controller.loadMore()),
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          PinnedHeaderSliver(
            child: ColoredBox(
              color: WsColors.surfaceSubtle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(child: _searchField(compact: true)),
                    if (isQrScannerSupported)
                      _ReadQrButton(onPressed: _openQrScanner),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: _filterRow(compact: true),
            ),
          ),
          if (hasActiveFilters)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _selectedFilters(),
              ),
            ),
          if (!controller.hasLoadError)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _countAndSort(controller, compact: true),
              ),
            ),
          if (controller.hasLoadError)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              sliver: SliverToBoxAdapter(
                child: _OrdersLoadErrorState(
                  compact: true,
                  onRetry: () => unawaited(controller.loadInitial()),
                ),
              ),
            )
          else ...[
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            _OrdersListSliverBody(controller: controller),
          ],
        ],
      ),
    );
  }
}

class _WideHeader extends StatelessWidget {
  final VoidCallback onNewOrder;

  const _WideHeader({required this.onNewOrder});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: WsSpacing.pageMargin,
        vertical: WsSpacing.lg,
      ),
      decoration: const BoxDecoration(
        color: WsColors.surface,
        border: Border(bottom: BorderSide(color: WsColors.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
          child: WsPageHeader(
            title: _title,
            subtitle: _subtitle,
            action: OrdersListNewOrderButton(onPressed: onNewOrder),
          ),
        ),
      ),
    );
  }
}

/// Abre o leitor do QR da OS.
class _ReadQrButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _ReadQrButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'ordersList.readQrButton',
      button: true,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: WsColors.textPrimary,
          backgroundColor: WsColors.surface,
          side: const BorderSide(color: WsColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(WsRadius.sm),
          ),
          textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
        ).touchSafe(context),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(Symbols.qr_code_scanner, size: 18, color: WsColors.primary),
            Text('Ler QR', maxLines: 1, softWrap: false),
          ],
        ),
      ),
    );
  }
}

/// Um card da grade (largo ou compacto).
class _OrderGridCard extends StatelessWidget {
  final ServiceOrderSummary order;
  final bool compact;

  const _OrderGridCard({required this.order, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return WsOrderCard.fromSummary(
      order: order,
      semanticsId: 'ordersList.card.${order.id}',
      showDetails: true,
      compact: compact,
      onTap: () => WsNavigator.pushServiceOrderDetails(context, order.id),
    );
  }
}

/// Estados de carregamento e vazio e a lista, como slivers, no compacto.
/// O estado vazio não rola, para o título, a busca e os filtros continuarem
/// visíveis.
class _OrdersListSliverBody extends StatelessWidget {
  final ServiceOrdersListController controller;

  const _OrdersListSliverBody({required this.controller});

  @override
  Widget build(BuildContext context) {
    if (controller.isLoadingInitial) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (controller.items.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: EmptyListWidget(
            message: 'Nenhuma ordem de serviço encontrada',
          ),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      sliver: SliverList.separated(
        itemCount: controller.items.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) =>
            _OrdersListItem(controller: controller, index: index),
      ),
    );
  }
}

class _OrdersLoadErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  final bool compact;

  const _OrdersLoadErrorState({required this.onRetry, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return WsStateCard(
      icon: Symbols.cloud_off,
      title: 'Não foi possível carregar as ordens de serviço.',
      message: 'Verifique a conexão e tente novamente.',
      compact: compact,
      action: Semantics(
        identifier: 'ordersList.retry',
        button: true,
        child: OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Symbols.refresh, size: 18),
          label: const Text('Tentar novamente'),
        ),
      ),
    );
  }
}

/// Um card da lista ou, no último índice, o rodapé.
class _OrdersListItem extends StatelessWidget {
  final ServiceOrdersListController controller;
  final int index;

  const _OrdersListItem({required this.controller, required this.index});

  @override
  Widget build(BuildContext context) {
    final items = controller.items;
    if (index == items.length) {
      return _OrdersListFooter(controller: controller);
    }
    return _OrderGridCard(order: items[index], compact: true);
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
