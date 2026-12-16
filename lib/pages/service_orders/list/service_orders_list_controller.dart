import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/pageable/page_model.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_query.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';

enum ServiceOrderSortField {
  entryDate('entryDate', 'Data de entrada'),
  customerName('name', 'Cliente'),
  status('status', 'Status');

  const ServiceOrderSortField(this.apiField, this.label);
  final String apiField;
  final String label;
}

enum _LoadKind { initial, more, refresh }

class ServiceOrdersListController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  ServiceOrdersListController({
    required ServiceOrderRepository serviceOrderRepository,
    ServiceOrderQuery initialQuery = const ServiceOrderQuery(size: 12),
  }) : _repository = serviceOrderRepository,
       _query = initialQuery {
    _loadCommand = LatestCommand<_LoadKind, Page<ServiceOrderSummary>>(
      _fetchPage,
      onResult: _onResult,
    )..addListener(notifyListeners);
  }

  final ServiceOrderRepository _repository;
  late final LatestCommand<_LoadKind, Page<ServiceOrderSummary>> _loadCommand;

  ServiceOrderQuery _query;
  final List<ServiceOrderSummary> _items = [];
  int _totalElements = 0;
  bool _hasMore = true;
  bool _loadMoreFailed = false;
  bool _hasLoadError = false;
  _LoadKind _latestKind = _LoadKind.initial;
  ServiceOrderSortField _sortField = ServiceOrderSortField.entryDate;
  bool _sortDesc = true;

  ServiceOrderQuery get query => _query;
  List<ServiceOrderSummary> get items => List.unmodifiable(_items);
  int get totalElements => _totalElements;
  bool get hasMore => _hasMore;
  bool get loadMoreFailed => _loadMoreFailed;
  bool get hasLoadError => _hasLoadError;
  bool get isLoadingInitial =>
      _loadCommand.running && _latestKind == _LoadKind.initial;
  bool get isLoadingMore =>
      _loadCommand.running && _latestKind == _LoadKind.more;
  ServiceOrderSortField get sortField => _sortField;
  bool get sortDesc => _sortDesc;

  Future<void> loadInitial() async {
    _hasLoadError = false;
    await _execute(_LoadKind.initial);
  }

  /// Recarrega a primeira página mantendo os itens atuais na tela e sem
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
    final trimmed = term.trim();
    _query = _query.copyWith(
      q: trimmed.isEmpty ? null : trimmed,
      clearQ: trimmed.isEmpty,
      page: 0,
    );
    await loadInitial();
  }

  Future<void> toggleStatus(StatusEnum status) async {
    final next = List<StatusEnum>.from(_query.status);
    if (next.contains(status)) {
      next.remove(status);
    } else {
      next.add(status);
    }
    _query = _query.copyWith(status: next, page: 0);
    await loadInitial();
  }

  Future<void> setUrgency(bool? urgency) async {
    _query = _query.copyWith(
      urgency: urgency,
      clearUrgency: urgency == null,
      page: 0,
    );
    await loadInitial();
  }

  Future<void> setRevision(bool? revision) async {
    _query = _query.copyWith(
      revision: revision,
      clearRevision: revision == null,
      page: 0,
    );
    await loadInitial();
  }

  Future<void> applyFilters(ServiceOrderQuery nextQuery) async {
    _query = nextQuery.copyWith(page: 0, sort: _buildSortParam());
    await loadInitial();
  }

  Future<void> clearFilters() async {
    _query = ServiceOrderQuery(
      q: _query.q,
      size: _query.size,
      sort: _buildSortParam(),
    );
    await loadInitial();
  }

  Future<void> toggleSort(ServiceOrderSortField field) async {
    if (_sortField == field) {
      _sortDesc = !_sortDesc;
    } else {
      _sortField = field;
      _sortDesc = field == ServiceOrderSortField.entryDate;
    }
    _query = _query.copyWith(sort: _buildSortParam(), page: 0);
    await loadInitial();
  }

  String _buildSortParam() =>
      '${_sortField.apiField},${_sortDesc ? 'desc' : 'asc'}';

  Future<Result<Page<ServiceOrderSummary>>?> _execute(_LoadKind kind) {
    _latestKind = kind;
    return _loadCommand.execute(kind);
  }

  Future<Result<Page<ServiceOrderSummary>>> _fetchPage(_LoadKind kind) {
    final nextPage = switch (kind) {
      _LoadKind.more => _query.page + 1,
      _LoadKind.initial || _LoadKind.refresh => 0,
    };
    final requestQuery = _query.copyWith(
      page: nextPage,
      sort: _query.sort ?? _buildSortParam(),
    );
    return _repository.list(requestQuery);
  }

  void _onResult(_LoadKind kind, Result<Page<ServiceOrderSummary>> result) {
    switch (result) {
      case Ok(:final value):
        final isFirstPage = kind != _LoadKind.more;
        if (isFirstPage) {
          _items.clear();
        }
        _items.addAll(value.content);
        _query = _query.copyWith(
          page: isFirstPage ? 0 : _query.page + 1,
          sort: _query.sort ?? _buildSortParam(),
        );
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
        emitFailure(failure, 'Não foi possível carregar as ordens de serviço.');
    }
  }

  @override
  void dispose() {
    _loadCommand.dispose();
    super.dispose();
  }
}
