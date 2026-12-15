import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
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
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';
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
          targetDeviceId: targetDeviceId,
          absorbedDeviceIds: absorbedDeviceIds,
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

  void _handleShowAll() {
    setState(() {
      _activeFilter = null;
      _searchQuery = '';
      _currentPage = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 800;
    final horizontalPadding = isMobile ? WsSpacing.lg : WsSpacing.xxl;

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

              final hasSearchQuery = _searchQuery.trim().isNotEmpty;
              final filtered = _filterItems(items);
              final totalPages = filtered.isEmpty
                  ? 1
                  : (filtered.length / _pageSize).ceil();
              final safePage = _currentPage.clamp(0, totalPages - 1);
              final start = safePage * _pageSize;
              final end = (start + _pageSize).clamp(0, filtered.length);
              final pageItems = filtered.sublist(start, end);

              final queueEmpty = items.isEmpty || pendingCount == 0;
              final showCompleted =
                  !hasSearchQuery &&
                  queueEmpty &&
                  (items.isEmpty ||
                      _activeFilter == DuplicateGroupResolution.pending);

              final Widget body;
              if (controller.isLoadingInitial && items.isEmpty) {
                body = const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                );
              } else if (controller.hasLoadError && items.isEmpty) {
                body = _LoadErrorState(
                  onRetry: () => unawaited(controller.loadInitial()),
                );
              } else if (pageItems.isEmpty) {
                body = _EmptyQueueState(
                  showCompleted: showCompleted,
                  mergedCount: mergedCount,
                  skippedCount: skippedCount,
                  onReload: _handleReload,
                  onShowAll: _handleShowAll,
                );
              } else {
                body = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < pageItems.length; i++) ...[
                      if (i > 0) const SizedBox(height: 20),
                      DuplicateGroupCard(
                        key: ValueKey(pageItems[i].id),
                        item: pageItems[i],
                        isMerging: controller.mergeCommand.running,
                        onMergeConfirmed: (target, absorbed) => unawaited(
                          _handleMerge(pageItems[i], target, absorbed),
                        ),
                        onSkip: () => _handleSkip(pageItems[i]),
                        onUndo: () => _handleUndo(pageItems[i]),
                        onSelectionChanged: (target, absorbed) {
                          final current =
                              _sessionOverrides[pageItems[i].id] ??
                              pageItems[i];
                          _sessionOverrides[pageItems[i].id] = current.copyWith(
                            targetDeviceId: target,
                            absorbedDeviceIds: absorbed,
                          );
                        },
                      ),
                    ],
                    if (totalPages > 1 || controller.hasMore) ...[
                      const SizedBox(height: 20),
                      if (totalPages > 1)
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
                      if (totalPages > 1 && controller.hasMore)
                        const SizedBox(height: 12),
                      if (controller.hasMore)
                        Center(child: _LoadMoreFooter(controller: controller)),
                    ],
                  ],
                );
              }

              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: WsSpacing.xl,
                ),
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
                          searchQuery: _searchQuery,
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
                        body,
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
    final buttonStyle = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      minimumSize: const Size(0, 32),
      textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
      foregroundColor: WsColors.textPrimary,
      side: const BorderSide(color: WsColors.border),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
      ),
    );

    final info = Text(
      'Página ${currentPage + 1} de $totalPages · $totalItems grupo(s)',
      style: WsTextStyles.bodySm.copyWith(
        color: WsColors.textSecondary,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    final buttons = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Semantics(
          identifier: 'duplicates.pagination.previous',
          button: true,
          child: OutlinedButton.icon(
            onPressed: currentPage > 0
                ? () => onPageChanged(currentPage - 1)
                : null,
            style: buttonStyle,
            icon: const Icon(Symbols.chevron_left, size: 16),
            label: const Text('Anterior'),
          ),
        ),
        Semantics(
          identifier: 'duplicates.pagination.next',
          button: true,
          child: OutlinedButton.icon(
            onPressed: currentPage + 1 < totalPages
                ? () => onPageChanged(currentPage + 1)
                : null,
            style: buttonStyle,
            iconAlignment: IconAlignment.end,
            icon: const Icon(Symbols.chevron_right, size: 16),
            label: const Text('Próxima'),
          ),
        ),
      ],
    );

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [info, buttons],
    );
  }
}

class _LoadMoreFooter extends StatelessWidget {
  final DuplicateMergeController controller;

  const _LoadMoreFooter({required this.controller});

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      minimumSize: const Size(0, 34),
      textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
      foregroundColor: WsColors.textPrimary,
      side: const BorderSide(color: WsColors.border),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
      ),
    );

    final loadMore = Semantics(
      identifier: 'duplicates.loadMore',
      button: true,
      child: OutlinedButton(
        onPressed: controller.isLoadingMore
            ? null
            : () => unawaited(
                controller.loadMoreFailed
                    ? controller.retryLoadMore()
                    : controller.loadMore(),
              ),
        style: style,
        child: Text(
          controller.isLoadingMore
              ? 'Carregando...'
              : controller.loadMoreFailed
              ? 'Tentar novamente'
              : 'Carregar mais grupos',
        ),
      ),
    );

    if (!controller.loadMoreFailed) return loadMore;

    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Text(
          'Não foi possível carregar mais grupos.',
          textAlign: TextAlign.center,
          style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
        ),
        loadMore,
      ],
    );
  }
}

class _EmptyQueueState extends StatelessWidget {
  final bool showCompleted;
  final int mergedCount;
  final int skippedCount;
  final VoidCallback onReload;
  final VoidCallback onShowAll;

  const _EmptyQueueState({
    required this.showCompleted,
    required this.mergedCount,
    required this.skippedCount,
    required this.onReload,
    required this.onShowAll,
  });

  @override
  Widget build(BuildContext context) {
    if (showCompleted) {
      return WsCard(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: WsColors.successTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Symbols.check_circle,
                size: 20,
                color: WsColors.success,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Higienização concluída!',
              textAlign: TextAlign.center,
              style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'Todos os grupos candidatos desta sessão foram revisados ($mergedCount unificado(s) · $skippedCount pulado(s) nesta sessão).',
              textAlign: TextAlign.center,
              style: WsTextStyles.bodySm.copyWith(
                color: WsColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                Semantics(
                  identifier: 'duplicates.empty.viewAll',
                  button: true,
                  child: OutlinedButton.icon(
                    onPressed: onShowAll,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 34),
                      textStyle: WsTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      foregroundColor: WsColors.textPrimary,
                      side: const BorderSide(color: WsColors.border),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(WsRadius.sm),
                        ),
                      ),
                    ),
                    icon: const Icon(Symbols.list_alt, size: 16),
                    label: const Text('Ver histórico revisado'),
                  ),
                ),
                Semantics(
                  identifier: 'duplicates.empty.reload',
                  button: true,
                  child: OutlinedButton.icon(
                    onPressed: onReload,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 34),
                      textStyle: WsTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      foregroundColor: WsColors.textPrimary,
                      side: const BorderSide(color: WsColors.border),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(WsRadius.sm),
                        ),
                      ),
                    ),
                    icon: const Icon(Symbols.refresh, size: 16),
                    label: const Text('Recarregar fila'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return WsCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Symbols.filter_list_off,
            size: 24,
            color: WsColors.textMuted,
          ),
          const SizedBox(height: 10),
          Text(
            'Nenhum grupo encontrado para os filtros selecionados.',
            textAlign: TextAlign.center,
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Semantics(
            identifier: 'duplicates.empty.showAll',
            button: true,
            child: TextButton(
              onPressed: onShowAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                minimumSize: const Size(0, 32),
                textStyle: WsTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              child: const Text('Mostrar todos os grupos'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _LoadErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return WsCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Symbols.error_outline, size: 24, color: WsColors.danger),
          const SizedBox(height: 10),
          Text(
            'Não foi possível carregar os candidatos a duplicado.',
            textAlign: TextAlign.center,
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Semantics(
            identifier: 'duplicates.error.retry',
            button: true,
            child: OutlinedButton.icon(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                minimumSize: const Size(0, 34),
                textStyle: WsTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                foregroundColor: WsColors.textPrimary,
                side: const BorderSide(color: WsColors.border),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(WsRadius.sm)),
                ),
              ),
              icon: const Icon(Symbols.refresh, size: 16),
              label: const Text('Tentar novamente'),
            ),
          ),
        ],
      ),
    );
  }
}
