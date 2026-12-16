import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/customer/customer_search_filter.dart';
import 'package:flutter_workshop_front/models/customer/minified_customer.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';

enum CustomerSortField {
  name('name', 'Nome'),
  id('id', 'Código');

  const CustomerSortField(this.apiField, this.label);
  final String apiField;
  final String label;
}

enum _LoadKind { initial, more, refresh }

class CustomersListController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  CustomersListController({required CustomerRepository customerRepository})
    : _repository = customerRepository {
    _loadCommand = LatestCommand<_LoadKind, Page<MinifiedCustomerModel>>(
      _fetchPage,
      onResult: _onResult,
    )..addListener(notifyListeners);
  }

  final CustomerRepository _repository;
  late final LatestCommand<_LoadKind, Page<MinifiedCustomerModel>> _loadCommand;

  final List<MinifiedCustomerModel> _items = [];
  String _searchTerm = '';
  int _page = 0;
  int _totalElements = 0;
  bool _hasMore = true;
  bool _loadMoreFailed = false;
  bool _hasLoadError = false;
  _LoadKind _latestKind = _LoadKind.initial;
  CustomerSortField _sortField = CustomerSortField.name;
  bool _sortAsc = true;

  List<MinifiedCustomerModel> get items => List.unmodifiable(_items);
  String get searchTerm => _searchTerm;
  int get totalElements => _totalElements;
  bool get hasMore => _hasMore;
  bool get loadMoreFailed => _loadMoreFailed;

  /// A última carga inicial falhou e não há clientes para mostrar; não
  /// confundir com uma busca sem resultado.
  bool get hasLoadError => _hasLoadError;
  bool get isLoadingInitial =>
      _loadCommand.running && _latestKind == _LoadKind.initial;
  bool get isLoadingMore =>
      _loadCommand.running && _latestKind == _LoadKind.more;
  CustomerSortField get sortField => _sortField;
  bool get sortAsc => _sortAsc;

  Future<void> loadInitial() async {
    _hasLoadError = false;
    await _execute(_LoadKind.initial);
  }

  /// Recarrega a primeira página mantendo os clientes atuais na tela, sem
  /// acionar o loader inicial (usado ao voltar de outra rota).
  Future<void> refresh() async {
    if (_loadCommand.running) return;
    await _execute(_LoadKind.refresh);
  }

  Future<void> loadMore() async {
    if (!_hasMore || _loadCommand.running || _loadMoreFailed || _hasLoadError) {
      return;
    }
    await _execute(_LoadKind.more);
  }

  Future<void> retryLoadMore() async {
    if (_loadCommand.running || _hasLoadError) return;
    _loadMoreFailed = false;
    await _execute(_LoadKind.more);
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

  Future<Result<Page<MinifiedCustomerModel>>?> _execute(_LoadKind kind) {
    _latestKind = kind;
    return _loadCommand.execute(kind);
  }

  Future<Result<Page<MinifiedCustomerModel>>> _fetchPage(_LoadKind kind) {
    final nextPage = switch (kind) {
      _LoadKind.more => _page + 1,
      _LoadKind.initial || _LoadKind.refresh => 0,
    };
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
    return _repository.searchCustomers(filter);
  }

  void _onResult(_LoadKind kind, Result<Page<MinifiedCustomerModel>> result) {
    switch (result) {
      case Ok(:final value):
        final isFirstPage = kind != _LoadKind.more;
        if (isFirstPage) {
          _items.clear();
        }
        _items.addAll(value.content);
        _page = isFirstPage ? 0 : _page + 1;
        _totalElements = value.totalElements;
        _hasMore = !value.last;
        _loadMoreFailed = false;
        _hasLoadError = false;
        return;
      case Err(:final failure):
        switch (kind) {
          case _LoadKind.initial:
            _items.clear();
            _totalElements = 0;
            _loadMoreFailed = false;
            _hasLoadError = true;
          case _LoadKind.refresh:
            _hasLoadError = _items.isEmpty;
          case _LoadKind.more:
            _loadMoreFailed = true;
        }
        emitFailure(failure, 'Não foi possível carregar os clientes.');
    }
  }

  @override
  void dispose() {
    _loadCommand.dispose();
    super.dispose();
  }
}
