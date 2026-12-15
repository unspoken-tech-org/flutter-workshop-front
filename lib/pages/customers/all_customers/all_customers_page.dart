import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/customers_list_controller.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/widgets/customer_list_card.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/widgets/customer_search_field.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/widgets/customers_empty_state.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/widgets/customers_list_shimmer.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_sort_pills.dart';
import 'package:flutter_workshop_front/widgets/shared/infinite_scroll_listener.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

class AllCustomersPage extends StatefulWidget {
  static const String route = 'all_customers';

  const AllCustomersPage({super.key});

  @override
  State<AllCustomersPage> createState() => _AllCustomersPageState();
}

class _AllCustomersPageState extends State<AllCustomersPage>
    with RefreshOnReturn<AllCustomersPage> {
  static const double _mobileBreakpoint = 800;

  late final CustomersListController _controller;
  final _scrollController = ScrollController();
  final _searchFieldKey = GlobalKey<CustomerSearchFieldState>();

  @override
  void initState() {
    super.initState();
    _controller = CustomersListController(
      customerRepository: context.read<CustomerRepository>(),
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
  Future<void> refreshOnReturn() => _controller.refresh();

  void _clearSearch() {
    final searchField = _searchFieldKey.currentState;
    if (searchField != null) {
      searchField.clear();
      return;
    }
    unawaited(_controller.updateSearch(''));
  }

  Widget _header(BuildContext context) {
    return WsPageHeader(
      title: 'Clientes',
      subtitle: 'Busque por nome, CPF/CNPJ, telefone, e-mail ou código',
      action: Semantics(
        identifier: 'customersList.addCustomer',
        button: true,
        child: FilledButton.icon(
          onPressed: () => WsNavigator.pushCustomerRegister(context),
          icon: const Icon(Symbols.person_add, size: 18),
          label: const Text('Adicionar Cliente'),
        ),
      ),
    );
  }

  Widget _searchField(
    CustomersListController controller, {
    bool compact = false,
  }) {
    return CustomerSearchField(
      key: _searchFieldKey,
      compact: compact,
      onChanged: (value) => unawaited(controller.updateSearch(value)),
      onClear: () => unawaited(controller.updateSearch('')),
    );
  }

  Widget _resultsHeader(
    CustomersListController controller, {
    bool compact = false,
  }) {
    final count = controller.totalElements;
    final label = count == 1 ? 'cliente encontrado' : 'clientes encontrados';
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: WsSpacing.sm,
      runSpacing: WsSpacing.xs,
      children: [
        // Sem contagem até a primeira página chegar: "0 clientes" seria falso.
        if (controller.isLoadingInitial)
          const SizedBox.shrink()
        else
          Text.rich(
            TextSpan(
              style: WsTextStyles.bodySm.copyWith(
                color: WsColors.textSecondary,
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              children: [
                TextSpan(
                  text: '$count',
                  style: const TextStyle(
                    color: WsColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(text: ' $label'),
              ],
            ),
          ),
        WsSortPills<CustomerSortField>(
          options: const [
            WsSortPillOption(
              value: CustomerSortField.name,
              label: 'Nome',
              semanticsIdentifier: 'customersList.sort.name',
            ),
            WsSortPillOption(
              value: CustomerSortField.id,
              label: 'Código',
              semanticsIdentifier: 'customersList.sort.id',
            ),
          ],
          selectedValue: controller.sortField,
          ascending: controller.sortAsc,
          compact: compact,
          onSelect: (field) => unawaited(controller.toggleSort(field)),
        ),
      ],
    );
  }

  Widget _listArea(CustomersListController controller, {bool compact = false}) {
    if (controller.isLoadingInitial) {
      return const CustomersListShimmer();
    }
    if (controller.hasLoadError) {
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: WsSpacing.xl),
        child: CustomersLoadErrorState(
          compact: compact,
          onRetry: () => unawaited(controller.loadInitial()),
        ),
      );
    }
    if (controller.items.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: WsSpacing.xl),
        child: CustomersEmptyState(
          compact: compact,
          onClearSearch: _clearSearch,
        ),
      );
    }
    return InfiniteScrollListener(
      scrollController: _scrollController,
      hasMore: controller.hasMore,
      isLoading: controller.isLoadingInitial,
      isLoadingMore: controller.isLoadingMore,
      loadMoreFailed: controller.loadMoreFailed,
      onLoadMore: () => unawaited(controller.loadMore()),
      child: ListView.separated(
        controller: _scrollController,
        padding: EdgeInsets.only(bottom: compact ? 160 : WsSpacing.xl),
        itemCount: controller.items.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == controller.items.length) {
            if (controller.loadMoreFailed) {
              return LoadMoreErrorFooter(
                message: 'Não foi possível carregar mais clientes.',
                onRetry: () => unawaited(controller.retryLoadMore()),
              );
            }
            if (controller.isLoadingMore) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return const SizedBox.shrink();
          }
          final customer = controller.items[index];
          return CustomerListCard(
            compact: compact,
            customer: customer,
            onTap: () =>
                WsNavigator.pushCustomerDetail(context, customer.customerId),
          );
        },
      ),
    );
  }

  Widget _addCustomerFab(BuildContext context) {
    return Semantics(
      identifier: 'customersList.addCustomer',
      button: true,
      child: FloatingActionButton.extended(
        onPressed: () => WsNavigator.pushCustomerRegister(context),
        tooltip: 'Adicionar Cliente',
        backgroundColor: WsColors.primary,
        foregroundColor: WsColors.onPrimary,
        elevation: 4,
        highlightElevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.lg),
        ),
        extendedPadding: const EdgeInsets.symmetric(horizontal: 16),
        extendedTextStyle: WsTextStyles.bodyMd.copyWith(
          fontWeight: FontWeight.w500,
          color: WsColors.onPrimary,
        ),
        icon: const Icon(
          Symbols.person_add,
          size: 20,
          color: WsColors.onPrimary,
        ),
        label: const Text('Adicionar Cliente'),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    CustomersListController controller,
    bool isMobile,
  ) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: _searchField(controller, compact: true),
          ),
          if (!controller.hasLoadError)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: _resultsHeader(controller, compact: true),
            )
          else
            const SizedBox(height: WsSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _listArea(controller, compact: true),
            ),
          ),
        ],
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
            border: Border(bottom: BorderSide(color: WsColors.border)),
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              WsSpacing.pageMargin,
              WsSpacing.xl,
              WsSpacing.pageMargin,
              0,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: WsSpacing.pageMaxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 20,
                  children: [
                    _searchField(controller),
                    if (!controller.hasLoadError)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _resultsHeader(controller),
                      ),
                    Expanded(child: _listArea(controller)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < _mobileBreakpoint;
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<CustomersListController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          floatingActionButton: isMobile ? _addCustomerFab(context) : null,
          floatingActionButtonLocation: isMobile
              ? FloatingActionButtonLocation.endFloat
              : null,
          child: Consumer<CustomersListController>(
            builder: (context, controller, _) =>
                _content(context, controller, isMobile),
          ),
        ),
      ),
    );
  }
}
