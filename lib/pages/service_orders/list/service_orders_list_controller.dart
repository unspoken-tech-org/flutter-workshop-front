import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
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

class ServiceOrdersListController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  ServiceOrdersListController({
    required ServiceOrderRepository serviceOrderRepository,
    ServiceOrderQuery initialQuery = const ServiceOrderQuery(size: 12),
  }) : _repository = serviceOrderRepository,
       _query = initialQuery {
    loadCommand = Command<bool, void>(_fetchPage)..addListener(notifyListeners);
  }

  final ServiceOrderRepository _repository;
  late final Command<bool, void> loadCommand;

  ServiceOrderQuery _query;
  final List<ServiceOrderSummary> _items = [];
  int _totalElements = 0;
  bool _hasMore = true;
  bool _loadMoreFailed = false;
  bool _isLoadingMore = false;
  bool _isRefreshing = false;
  ServiceOrderSortField _sortField = ServiceOrderSortField.entryDate;
  bool _sortDesc = true;

  ServiceOrderQuery get query => _query;
  List<ServiceOrderSummary> get items => List.unmodifiable(_items);
  int get totalElements => _totalElements;
  bool get hasMore => _hasMore;
  bool get loadMoreFailed => _loadMoreFailed;
  bool get isLoadingInitial =>
      loadCommand.running && !_isLoadingMore && !_isRefreshing;
  bool get isLoadingMore => _isLoadingMore;
  ServiceOrderSortField get sortField => _sortField;
  bool get sortDesc => _sortDesc;

  Future<void> loadInitial() => loadCommand.execute(false);

  /// Recarrega a primeira página mantendo os itens atuais na tela e sem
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

  Future<Result<void>> _fetchPage(bool append) async {
    _isLoadingMore = append;
    final nextPage = append ? _query.page + 1 : 0;
    final requestQuery = _query.copyWith(
      page: nextPage,
      sort: _query.sort ?? _buildSortParam(),
    );

    final result = await _repository.list(requestQuery);
    _isLoadingMore = false;

    switch (result) {
      case Ok(:final value):
        if (!append) {
          _items.clear();
        }
        _items.addAll(value.content);
        _query = requestQuery;
        _totalElements = value.totalElements;
        _hasMore = !value.last;
        _loadMoreFailed = false;
        notifyListeners();
        return const Ok(null);
      case Err(:final failure):
        if (append) {
          _loadMoreFailed = true;
        }
        emitFailure(failure, 'Não foi possível carregar as ordens de serviço.');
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
