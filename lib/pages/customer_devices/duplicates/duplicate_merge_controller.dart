import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_inputs.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';

class DuplicateMergeController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  DuplicateMergeController({
    required CustomerDeviceRepository customerDeviceRepository,
  }) : _repo = customerDeviceRepository {
    loadCommand = Command<bool, void>(_load)..addListener(notifyListeners);
    mergeCommand = Command<({int targetId, List<int> sourceIds}), void>(_merge)
      ..addListener(notifyListeners);
  }

  final CustomerDeviceRepository _repo;

  late final Command<bool, void> loadCommand;
  late final Command<({int targetId, List<int> sourceIds}), void> mergeCommand;

  final List<DuplicateCandidateGroup> _groups = [];
  int _page = 0;
  int _totalElements = 0;
  bool _hasMore = true;
  bool _loadMoreFailed = false;
  bool _isLoadingMore = false;

  List<DuplicateCandidateGroup> get groups => List.unmodifiable(_groups);
  int get totalElements => _totalElements;
  bool get hasMore => _hasMore;
  bool get loadMoreFailed => _loadMoreFailed;
  bool get isLoadingInitial => loadCommand.running && !_isLoadingMore;
  bool get isLoadingMore => _isLoadingMore;

  /// Falha na carga inicial (nenhum grupo carregado): a página mostra erro com
  /// nova tentativa em vez de um estado vazio.
  bool get hasLoadError => _groups.isEmpty && loadCommand.error != null;

  Future<void> loadInitial() => loadCommand.execute(false);

  Future<void> loadMore() async {
    if (!_hasMore || loadCommand.running || _loadMoreFailed) return;
    await loadCommand.execute(true);
  }

  Future<void> retryLoadMore() async {
    _loadMoreFailed = false;
    notifyListeners();
    await loadCommand.execute(true);
  }

  Future<Result<void>> _load(bool append) async {
    _isLoadingMore = append;
    final nextPage = append ? _page + 1 : 0;
    final result = await _repo.findDuplicateCandidates(
      page: nextPage,
      size: 20,
    );
    _isLoadingMore = false;

    switch (result) {
      case Ok(:final value):
        if (!append) _groups.clear();
        _groups.addAll(value.content);
        _page = nextPage;
        _totalElements = value.totalElements;
        _hasMore = !value.last;
        _loadMoreFailed = false;
        notifyListeners();
        return const Ok(null);
      case Err(:final failure):
        if (append) _loadMoreFailed = true;
        emitFailure(
          failure,
          'Não foi possível carregar os candidatos a duplicado.',
        );
        notifyListeners();
        return Err(failure);
    }
  }

  Future<bool> merge({
    required int targetId,
    required List<int> sourceIds,
  }) async {
    final res = await mergeCommand.execute((
      targetId: targetId,
      sourceIds: sourceIds,
    ));
    return res is Ok<void>;
  }

  Future<Result<void>> _merge(
    ({int targetId, List<int> sourceIds}) args,
  ) async {
    final result = await _repo.merge(
      args.targetId,
      MergeCustomerDevicesInput(sourceIds: args.sourceIds),
    );
    switch (result) {
      case Ok():
        emitSuccess('Aparelhos unificados com sucesso.');
        await loadInitial();
        return const Ok(null);
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível unificar os aparelhos.');
        return Err(failure);
    }
  }

  @override
  void dispose() {
    loadCommand.dispose();
    mergeCommand.dispose();
    super.dispose();
  }
}
