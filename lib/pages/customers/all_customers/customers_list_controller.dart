import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/customer/customer_search_filter.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';

enum CustomerSortField {
  name('name', 'Nome'),
  id('id', 'Código');

  const CustomerSortField(this.apiField, this.label);
  final String apiField;
  final String label;
}

class CustomersListController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  CustomersListController({required CustomerRepository customerRepository})
    : _repository = customerRepository {
    loadCommand = Command<bool, void>(_fetchPage)..addListener(notifyListeners);
  }

  final CustomerRepository _repository;
  late final Command<bool, void> loadCommand;

  final List<MinifiedCustomerModel> _items = [];
  String _searchTerm = '';
  int _page = 0;
  int _totalElements = 0;
  bool _hasMore = true;
  bool _loadMoreFailed = false;
  bool _isLoadingMore = false;
  bool _isRefreshing = false;
  CustomerSortField _sortField = CustomerSortField.name;
  bool _sortAsc = true;

  List<MinifiedCustomerModel> get items => List.unmodifiable(_items);
  String get searchTerm => _searchTerm;
  int get totalElements => _totalElements;
  bool get hasMore => _hasMore;
  bool get loadMoreFailed => _loadMoreFailed;
  bool get isLoadingInitial =>
      loadCommand.running && !_isLoadingMore && !_isRefreshing;
  bool get isLoadingMore => _isLoadingMore;

  /// A última carga falhou e não há clientes para mostrar; não confundir com
  /// uma busca sem resultado.
  bool get hasLoadError => _items.isEmpty && loadCommand.error != null;
  CustomerSortField get sortField => _sortField;
  bool get sortAsc => _sortAsc;

  Future<void> loadInitial() => loadCommand.execute(false);

  /// Recarrega a primeira página mantendo os clientes atuais na tela, sem
  /// acionar o loader inicial (usado ao voltar de outra rota).
  Future<void> refresh() async {
    if (loadCommand.running) return;
    _isRefreshing = true;
    notifyListeners();
    try {
      await loadCommand.execute(false);
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore || loadCommand.running || _loadMoreFailed) return;
    await loadCommand.execute(true);
  }

  Future<void> retryLoadMore() async {
    _loadMoreFailed = false;
    notifyListeners();
    await loadCommand.execute(true);
  }

  Future<void> updateSearch(String term) async {
    _searchTerm = term.trim();
    await loadInitial();
  }

  Future<void> toggleSort(CustomerSortField field) async {
    if (_sortField == field) {
      _sortAsc = !_sortAsc;
    } else {
      _sortField = field;
      _sortAsc = true;
    }
    await loadInitial();
  }

  Future<Result<void>> _fetchPage(bool append) async {
    _isLoadingMore = append;
    final nextPage = append ? _page + 1 : 0;
    final baseFilter =
        CustomerSearchFilter.getCustomerSearchFilter(
          _searchTerm,
          page: nextPage,
          size: 15,
        ) ??
        CustomerSearchFilter(page: nextPage, size: 15);

    final filter = baseFilter.copyWith(
      ordenation: Ordenation(
        orderByField: _sortField.apiField,
        orderByDirection: _sortAsc ? 'ASC' : 'DESC',
      ),
    );

    final result = await _repository.searchCustomers(filter);
    _isLoadingMore = false;

    switch (result) {
      case Ok(:final value):
        if (!append) _items.clear();
        _items.addAll(value.content);
        _page = nextPage;
        _totalElements = value.totalElements;
        _hasMore = !value.last;
        _loadMoreFailed = false;
        notifyListeners();
        return const Ok(null);
      case Err(:final failure):
        if (append) _loadMoreFailed = true;
        emitFailure(failure, 'Não foi possível carregar os clientes.');
        notifyListeners();
        return Err(failure);
    }
  }

  @override
  void dispose() {
    loadCommand.dispose();
    super.dispose();
  }
}
