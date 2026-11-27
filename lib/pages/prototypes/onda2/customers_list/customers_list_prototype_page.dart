import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/models/customers_list_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/widgets/prototype_customer_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/customers_list/widgets/quick_customer_register_dialog.dart';
import 'package:flutter_workshop_front/widgets/ws_search_bar_widget.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_sort_pills.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/infinite_scroll_listener.dart';

enum _CustomerSortField { name, id }

class CustomersListPrototypePage extends StatefulWidget {
  static const String route = 'proto-customers-list';

  const CustomersListPrototypePage({super.key});

  @override
  State<CustomersListPrototypePage> createState() =>
      _CustomersListPrototypePageState();
}

class _CustomersListPrototypePageState
    extends State<CustomersListPrototypePage> {
  static const int _pageSize = 8;
  static const List<WsSortPillOption<_CustomerSortField>> _sortOptions = [
    WsSortPillOption(
      value: _CustomerSortField.name,
      label: 'Nome',
      semanticsIdentifier: 'proto.customersList.sort.name',
    ),
    WsSortPillOption(
      value: _CustomerSortField.id,
      label: 'ID / Cadastro',
      semanticsIdentifier: 'proto.customersList.sort.id',
    ),
  ];

  final ScrollController _scrollController = ScrollController();
  final List<MockCustomerListItem> _allCustomers =
      List<MockCustomerListItem>.from(CustomersListMockData.initialCustomers);

  String _searchTerm = '';
  _CustomerSortField _sortField = _CustomerSortField.name;
  bool _sortAscending = true;
  int _loadedCount = _pageSize;
  bool _isLoadingMore = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<MockCustomerListItem> get _filteredCustomers {
    final query = _searchTerm.trim().toLowerCase();
    final digitsQuery = BrFormat.digitsOnly(query);

    final list = _allCustomers.where((c) {
      if (query.isEmpty) return true;
      final matchesName = c.name.toLowerCase().contains(query);
      final matchesId = c.customerId.toString().contains(query);
      final matchesEmail = c.email?.toLowerCase().contains(query) ?? false;
      final matchesDigits =
          digitsQuery.isNotEmpty &&
          (c.cpf.contains(digitsQuery) || c.mainPhone.contains(digitsQuery));

      return matchesName || matchesId || matchesEmail || matchesDigits;
    }).toList();

    list.sort((a, b) {
      final cmp = switch (_sortField) {
        _CustomerSortField.name => a.name.compareTo(b.name),
        _CustomerSortField.id => a.customerId.compareTo(b.customerId),
      };
      return _sortAscending ? cmp : -cmp;
    });

    return list;
  }

  void _handleLoadMore() {
    final total = _filteredCustomers.length;
    if (_isLoadingMore || _loadedCount >= total) return;

    setState(() => _isLoadingMore = true);
    Future<void>.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _loadedCount = (_loadedCount + _pageSize).clamp(0, total);
        _isLoadingMore = false;
      });
    });
  }

  Future<void> _openQuickRegister() async {
    final nextId =
        _allCustomers.fold<int>(
          100,
          (maxId, c) => c.customerId > maxId ? c.customerId : maxId,
        ) +
        1;
    final created = await showDialog<MockCustomerListItem>(
      context: context,
      builder: (_) => QuickCustomerRegisterDialog(nextCustomerId: nextId),
    );
    if (created == null || !mounted) return;

    setState(() {
      _allCustomers.insert(0, created);
      _loadedCount += 1;
    });

    SnackBarUtil().hideCurrent();
    SnackBarUtil().showSuccess(
      'Cliente "${created.name}" (#${created.customerId}) cadastrado.',
    );
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchTerm = value;
      _loadedCount = _pageSize;
    });
  }

  void _onSearchCleared() {
    setState(() {
      _searchTerm = '';
      _loadedCount = _pageSize;
    });
  }

  void _onSortSelected(_CustomerSortField field) {
    setState(() {
      if (_sortField == field) {
        _sortAscending = !_sortAscending;
      } else {
        _sortField = field;
        _sortAscending = field == _CustomerSortField.name;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredCustomers;
    final visible = filtered.take(_loadedCount).toList();
    final hasMore = visible.length < filtered.length;

    return WsScaffold(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                _CustomersListHeader(onAddCustomer: _openQuickRegister),
                const SizedBox(height: 16),
                WsSearchBarWidget(
                  labelText: 'Buscar por nome, CPF, ID ou telefone',
                  semanticsIdentifier: 'proto.customersList.search',
                  onChanged: _onSearchChanged,
                  onClear: _onSearchCleared,
                ),
                const SizedBox(height: 12),
                _CustomersToolbar(
                  totalMatched: filtered.length,
                  sortField: _sortField,
                  sortAscending: _sortAscending,
                  sortOptions: _sortOptions,
                  onSortSelected: _onSortSelected,
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: visible.isEmpty
                      ? const EmptyListWidget(
                          message: 'Nenhum cliente encontrado',
                        )
                      : _CustomersInfiniteListBody(
                          scrollController: _scrollController,
                          customers: visible,
                          hasMore: hasMore,
                          isLoadingMore: _isLoadingMore,
                          onLoadMore: _handleLoadMore,
                          onCustomerTap: () =>
                              WsNavigator.pushOnda2CustomerDevices(context),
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

class _CustomersListHeader extends StatelessWidget {
  final VoidCallback onAddCustomer;

  const _CustomersListHeader({required this.onAddCustomer});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 460;
        const title = Text('Clientes', style: WsTextStyles.h1);
        final addButton = Semantics(
          identifier: 'proto.customersList.add',
          child: TextButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Adicionar Cliente'),
            onPressed: onAddCustomer,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              backgroundColor: WsColors.primaryDark,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        );

        if (isCompact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [title, addButton],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(child: title),
            addButton,
          ],
        );
      },
    );
  }
}

class _CustomersToolbar extends StatelessWidget {
  final int totalMatched;
  final _CustomerSortField sortField;
  final bool sortAscending;
  final List<WsSortPillOption<_CustomerSortField>> sortOptions;
  final ValueChanged<_CustomerSortField> onSortSelected;

  const _CustomersToolbar({
    required this.totalMatched,
    required this.sortField,
    required this.sortAscending,
    required this.sortOptions,
    required this.onSortSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Text(
            '$totalMatched cliente${totalMatched == 1 ? '' : 's'} encontrado${totalMatched == 1 ? '' : 's'}',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
          WsSortPills<_CustomerSortField>(
            options: sortOptions,
            selectedValue: sortField,
            ascending: sortAscending,
            onSelect: onSortSelected,
          ),
        ],
      ),
    );
  }
}

class _CustomersInfiniteListBody extends StatelessWidget {
  final ScrollController scrollController;
  final List<MockCustomerListItem> customers;
  final bool hasMore;
  final bool isLoadingMore;
  final VoidCallback onLoadMore;
  final VoidCallback onCustomerTap;

  const _CustomersInfiniteListBody({
    required this.scrollController,
    required this.customers,
    required this.hasMore,
    required this.isLoadingMore,
    required this.onLoadMore,
    required this.onCustomerTap,
  });

  @override
  Widget build(BuildContext context) {
    final showFooter = isLoadingMore;

    return InfiniteScrollListener(
      scrollController: scrollController,
      hasMore: hasMore,
      isLoading: false,
      isLoadingMore: isLoadingMore,
      loadMoreFailed: false,
      onLoadMore: onLoadMore,
      child: ListView.separated(
        controller: scrollController,
        padding: const EdgeInsets.only(top: 4, bottom: 24),
        itemCount: customers.length + (showFooter ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index == customers.length) {
            return const _InfiniteScrollLoadingFooter();
          }
          return PrototypeCustomerCard(
            customer: customers[index],
            onTap: onCustomerTap,
          );
        },
      ),
    );
  }
}

class _InfiniteScrollLoadingFooter extends StatelessWidget {
  const _InfiniteScrollLoadingFooter();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}
