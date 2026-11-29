import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/customers/all_customers/customers_list_controller.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_sort_pills.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:flutter_workshop_front/widgets/shared/infinite_scroll_listener.dart';
import 'package:flutter_workshop_front/widgets/ws_search_bar_widget.dart';
import 'package:provider/provider.dart';

class AllCustomersPage extends StatefulWidget {
  static const String route = 'all_customers';

  const AllCustomersPage({super.key});

  @override
  State<AllCustomersPage> createState() => _AllCustomersPageState();
}

class _AllCustomersPageState extends State<AllCustomersPage> {
  late final CustomersListController _controller;
  final _scrollController = ScrollController();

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
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<CustomersListController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          child: Consumer<CustomersListController>(
            builder: (context, controller, _) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: WsSpacing.pageMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: WsSpacing.md,
                          children: [
                            WsPageHeader(
                              title: 'Clientes',
                              subtitle:
                                  'Busque por nome, CPF, telefone, e-mail ou código',
                              action: Semantics(
                                identifier: 'customersList.addCustomer',
                                button: true,
                                child: FilledButton.icon(
                                  onPressed: () =>
                                      WsNavigator.pushCustomerRegister(context),
                                  icon: const Icon(Icons.person_add_outlined),
                                  label: const Text('Adicionar Cliente'),
                                ),
                              ),
                            ),
                            WsSearchBarWidget(
                              semanticsIdentifier: 'customersList.searchField',
                              labelText:
                                  'Buscar cliente por nome, CPF, telefone ou código...',
                              onChanged: (v) =>
                                  unawaited(controller.updateSearch(v)),
                              onClear: () =>
                                  unawaited(controller.updateSearch('')),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${controller.totalElements} clientes encontrados',
                                  style: WsTextStyles.caption.copyWith(
                                    color: WsColors.textSecondary,
                                  ),
                                ),
                                WsSortPills<CustomerSortField>(
                                  options: const [
                                    WsSortPillOption(
                                      value: CustomerSortField.name,
                                      label: 'Nome',
                                      semanticsIdentifier:
                                          'customersList.sort.name',
                                    ),
                                    WsSortPillOption(
                                      value: CustomerSortField.id,
                                      label: 'Código',
                                      semanticsIdentifier:
                                          'customersList.sort.id',
                                    ),
                                  ],
                                  selectedValue: controller.sortField,
                                  ascending: controller.sortAsc,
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
                                message: 'Nenhum cliente encontrado.',
                              )
                            : InfiniteScrollListener(
                                scrollController: _scrollController,
                                hasMore: controller.hasMore,
                                isLoading: controller.isLoadingInitial,
                                isLoadingMore: controller.isLoadingMore,
                                loadMoreFailed: controller.loadMoreFailed,
                                onLoadMore: () =>
                                    unawaited(controller.loadMore()),
                                child: ListView.separated(
                                  controller: _scrollController,
                                  padding: const EdgeInsets.fromLTRB(
                                    24,
                                    8,
                                    24,
                                    24,
                                  ),
                                  itemCount: controller.items.length + 1,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    if (index == controller.items.length) {
                                      if (controller.loadMoreFailed) {
                                        return LoadMoreErrorFooter(
                                          message:
                                              'Não foi possível carregar mais clientes.',
                                          onRetry: () => unawaited(
                                            controller.retryLoadMore(),
                                          ),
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
                                      return const SizedBox.shrink();
                                    }
                                    final customer = controller.items[index];
                                    return Semantics(
                                      identifier:
                                          'customersList.card.${customer.customerId}',
                                      button: true,
                                      child: HoverableCard(
                                        onTap: () =>
                                            WsNavigator.pushCustomerDetail(
                                              context,
                                              customer.customerId,
                                            ),
                                        child: ListTile(
                                          leading: CircleAvatar(
                                            backgroundColor:
                                                WsColors.primaryTint,
                                            child: Text(
                                              customer.name.isNotEmpty
                                                  ? customer.name[0]
                                                        .toUpperCase()
                                                  : '?',
                                              style: const TextStyle(
                                                color: WsColors.primary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          title: Text(
                                            customer.name,
                                            style: WsTextStyles.h5,
                                          ),
                                          subtitle: Text(
                                            [
                                              '#${customer.customerId}',
                                              if (customer.cpf.isNotEmpty)
                                                customer.cpf,
                                              if (customer.mainPhone.isNotEmpty)
                                                customer.mainPhone,
                                              if (customer.email != null &&
                                                  customer.email!.isNotEmpty)
                                                customer.email!,
                                            ].join(' · '),
                                          ),
                                          trailing: const Icon(
                                            Icons.chevron_right,
                                            color: WsColors.textMuted,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
