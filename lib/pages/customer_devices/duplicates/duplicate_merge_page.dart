import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/refresh_on_return.dart';
import 'package:flutter_workshop_front/models/customer_device/duplicate_candidate_group.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/duplicate_merge_controller.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/widgets/duplicate_group_card.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/widgets/duplicate_merge_header.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';
import 'package:provider/provider.dart';

class DuplicateMergePage extends StatefulWidget {
  static const String route = 'duplicate_merge';

  const DuplicateMergePage({super.key});

  @override
  State<DuplicateMergePage> createState() => _DuplicateMergePageState();
}

class _DuplicateMergePageState extends State<DuplicateMergePage>
    with RefreshOnReturn<DuplicateMergePage> {
  static const int _pageSize = 3;

  late final DuplicateMergeController _controller;
  final Map<String, DuplicateGroupSessionItem> _sessionOverrides = {};
  DuplicateGroupResolution? _activeFilter = DuplicateGroupResolution.pending;
  String _searchQuery = '';
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _controller = DuplicateMergeController(
      customerDeviceRepository: context.read<CustomerDeviceRepository>(),
    );
    unawaited(_controller.loadInitial());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Future<void> refreshOnReturn() => _controller.loadInitial();

  String _groupKey(DuplicateCandidateGroup group) {
    final ids = group.devices.map((d) => d.id).toList()..sort();
    return '${group.customerId}-${ids.join('_')}';
  }

  List<DuplicateGroupSessionItem> _buildSessionItems() {
    final items = <DuplicateGroupSessionItem>[];
    final activeKeys = <String>{};

    for (final group in _controller.groups) {
      final key = _groupKey(group);
      activeKeys.add(key);
      final override = _sessionOverrides[key];
      if (override != null) {
        items.add(override);
      } else {
        final oldestId = group.devices.isEmpty
            ? 0
            : group.devices.map((d) => d.id).reduce((a, b) => a < b ? a : b);
        items.add(
          DuplicateGroupSessionItem(
            id: key,
            group: group,
            targetDeviceId: oldestId,
          ),
        );
      }
    }

    // Keep groups already merged in this session visible under "Unificados" / "Todos".
    for (final entry in _sessionOverrides.entries) {
      if (!activeKeys.contains(entry.key) &&
          entry.value.resolution == DuplicateGroupResolution.merged) {
        items.add(entry.value);
      }
    }

    return items;
  }

  List<DuplicateGroupSessionItem> _filterItems(
    List<DuplicateGroupSessionItem> items,
  ) {
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    return items.where((item) {
      if (_activeFilter != null && item.resolution != _activeFilter) {
        return false;
      }
      if (normalizedQuery.isEmpty) return true;

      final group = item.group;
      final matchesHeader =
          group.customerName.toLowerCase().contains(normalizedQuery) ||
          group.displayDeviceName.toLowerCase().contains(normalizedQuery);
      final matchesDevice = group.devices.any(
        (d) =>
            d.code.toLowerCase().contains(normalizedQuery) ||
            (d.label?.toLowerCase().contains(normalizedQuery) ?? false) ||
            (d.serialNumber?.toLowerCase().contains(normalizedQuery) ?? false),
      );
      return matchesHeader || matchesDevice;
    }).toList();
  }

  Future<void> _handleMerge(
    DuplicateGroupSessionItem item,
    int targetDeviceId,
    Set<int> absorbedDeviceIds,
  ) async {
    final ok = await _controller.merge(
      targetId: targetDeviceId,
      sourceIds: absorbedDeviceIds.toList(),
    );
    if (!mounted) return;

    setState(() {
      if (ok) {
        _sessionOverrides[item.id] = item.copyWith(
          resolution: DuplicateGroupResolution.merged,
          targetDeviceId: targetDeviceId,
          absorbedDeviceIds: absorbedDeviceIds,
          clearError: true,
        );
      } else {
        _sessionOverrides[item.id] = item.copyWith(
          lastMergeError:
              'Não foi possível unificar os aparelhos selecionados.',
        );
      }
    });
  }

  void _handleSkip(DuplicateGroupSessionItem item) {
    setState(() {
      _sessionOverrides[item.id] = item.copyWith(
        resolution: DuplicateGroupResolution.skipped,
        clearError: true,
      );
    });
    SnackBarUtil().hideCurrent();
    SnackBarUtil().showInfo(
      'Grupo pulado por agora (voltará a aparecer ao recarregar a página).',
    );
  }

  void _handleUndo(DuplicateGroupSessionItem item) {
    setState(() {
      _sessionOverrides.remove(item.id);
    });
  }

  void _handleReload() {
    setState(() {
      _sessionOverrides.clear();
      _activeFilter = DuplicateGroupResolution.pending;
      _searchQuery = '';
      _currentPage = 0;
    });
    unawaited(_controller.loadInitial());
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _controller,
      child: ProviderUiMessageListener<DuplicateMergeController>(
        child: WsScaffold(
          backgroundColor: WsColors.surfaceSubtle,
          child: Consumer<DuplicateMergeController>(
            builder: (context, controller, _) {
              final items = _buildSessionItems();
              final pendingCount = items
                  .where(
                    (i) => i.resolution == DuplicateGroupResolution.pending,
                  )
                  .length;
              final mergedCount = items
                  .where((i) => i.resolution == DuplicateGroupResolution.merged)
                  .length;
              final skippedCount = items
                  .where(
                    (i) => i.resolution == DuplicateGroupResolution.skipped,
                  )
                  .length;
              final reviewedCount = mergedCount + skippedCount;

              final filtered = _filterItems(items);
              final totalPages = filtered.isEmpty
                  ? 1
                  : (filtered.length / _pageSize).ceil();
              final safePage = _currentPage.clamp(0, totalPages - 1);
              final start = safePage * _pageSize;
              final end = (start + _pageSize).clamp(0, filtered.length);
              final pageItems = filtered.sublist(start, end);

              final allReviewed = items.isNotEmpty && pendingCount == 0;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: WsSpacing.pageMaxWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DuplicateMergeHeader(
                          totalCount: items.length,
                          reviewedCount: reviewedCount,
                          pendingCount: pendingCount,
                          mergedCount: mergedCount,
                          skippedCount: skippedCount,
                          activeFilter: _activeFilter,
                          onFilterChanged: (filter) {
                            setState(() {
                              _activeFilter = filter;
                              _currentPage = 0;
                            });
                          },
                          onSearchChanged: (query) {
                            setState(() {
                              _searchQuery = query;
                              _currentPage = 0;
                            });
                          },
                          onSearchClear: () {
                            setState(() {
                              _searchQuery = '';
                              _currentPage = 0;
                            });
                          },
                          onReload: _handleReload,
                        ),
                        const SizedBox(height: 20),
                        if (controller.isLoadingInitial && items.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (pageItems.isEmpty)
                          _EmptyQueueState(
                            allReviewed: allReviewed,
                            mergedCount: mergedCount,
                            skippedCount: skippedCount,
                            hasSearchQuery: _searchQuery.trim().isNotEmpty,
                            onReload: _handleReload,
                            onShowAll: () => setState(() {
                              _activeFilter = null;
                              _currentPage = 0;
                            }),
                          )
                        else ...[
                          for (var i = 0; i < pageItems.length; i++) ...[
                            if (i > 0) const SizedBox(height: 16),
                            DuplicateGroupCard(
                              key: ValueKey(pageItems[i].id),
                              item: pageItems[i],
                              isMerging: controller.mergeCommand.running,
                              onMergeConfirmed: (target, absorbed) => unawaited(
                                _handleMerge(pageItems[i], target, absorbed),
                              ),
                              onSkip: () => _handleSkip(pageItems[i]),
                              onUndo: () => _handleUndo(pageItems[i]),
                            ),
                          ],
                          if (totalPages > 1) ...[
                            const SizedBox(height: 20),
                            _PaginationBar(
                              currentPage: safePage,
                              totalPages: totalPages,
                              totalItems: filtered.length,
                              onPageChanged: (nextPage) {
                                setState(() {
                                  _currentPage = nextPage;
                                });
                              },
                            ),
                          ],
                          if (controller.hasMore) ...[
                            const SizedBox(height: 16),
                            Center(
                              child: Semantics(
                                identifier: 'duplicates.loadMore',
                                button: true,
                                child: OutlinedButton(
                                  onPressed: controller.isLoadingMore
                                      ? null
                                      : () => unawaited(controller.loadMore()),
                                  child: Text(
                                    controller.isLoadingMore
                                        ? 'Carregando...'
                                        : 'Carregar mais grupos',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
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

class _PaginationBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final ValueChanged<int> onPageChanged;

  const _PaginationBar({
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WsColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Página ${currentPage + 1} de $totalPages · $totalItems grupo(s)',
            style: WsTextStyles.body2.copyWith(color: WsColors.textSecondary),
          ),
          Row(
            children: [
              Semantics(
                identifier: 'duplicates.pagination.previous',
                button: true,
                child: OutlinedButton.icon(
                  onPressed: currentPage > 0
                      ? () => onPageChanged(currentPage - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                  label: const Text('Anterior'),
                ),
              ),
              const SizedBox(width: 8),
              Semantics(
                identifier: 'duplicates.pagination.next',
                button: true,
                child: OutlinedButton.icon(
                  onPressed: currentPage + 1 < totalPages
                      ? () => onPageChanged(currentPage + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                  label: const Text('Próxima'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyQueueState extends StatelessWidget {
  final bool allReviewed;
  final int mergedCount;
  final int skippedCount;
  final bool hasSearchQuery;
  final VoidCallback onReload;
  final VoidCallback onShowAll;

  const _EmptyQueueState({
    required this.allReviewed,
    required this.mergedCount,
    required this.skippedCount,
    required this.hasSearchQuery,
    required this.onReload,
    required this.onShowAll,
  });

  @override
  Widget build(BuildContext context) {
    if (allReviewed && !hasSearchQuery) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        decoration: BoxDecoration(
          color: WsColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: WsColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 64,
              color: WsColors.success,
            ),
            const SizedBox(height: 16),
            Text(
              'Higienização concluída!',
              style: WsTextStyles.h2.copyWith(color: WsColors.dark),
            ),
            const SizedBox(height: 8),
            Text(
              'Todos os grupos candidatos desta sessão foram revisados ($mergedCount unificado(s) · $skippedCount pulado(s) nesta sessão).',
              textAlign: TextAlign.center,
              style: WsTextStyles.body1.copyWith(color: WsColors.textSecondary),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                Semantics(
                  identifier: 'duplicates.empty.viewAll',
                  button: true,
                  child: OutlinedButton.icon(
                    onPressed: onShowAll,
                    icon: const Icon(Icons.list_alt),
                    label: const Text('Ver histórico revisado'),
                  ),
                ),
                Semantics(
                  identifier: 'duplicates.empty.reload',
                  button: true,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: WsColors.primary,
                      foregroundColor: WsColors.onPrimary,
                    ),
                    onPressed: onReload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Recarregar fila'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const EmptyListWidget(
            message: 'Nenhum grupo encontrado para os filtros selecionados.',
            imageWidth: 140,
            imageHeight: 140,
          ),
          const SizedBox(height: 12),
          Semantics(
            identifier: 'duplicates.empty.showAll',
            button: true,
            child: OutlinedButton(
              onPressed: onShowAll,
              child: const Text('Mostrar todos os grupos'),
            ),
          ),
        ],
      ),
    );
  }
}
