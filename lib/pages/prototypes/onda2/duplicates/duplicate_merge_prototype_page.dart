import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_mock_data.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/widgets/duplicate_group_card.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/widgets/duplicate_merge_header.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/widgets/onda2_prototype_scaffold.dart';
import 'package:flutter_workshop_front/widgets/shared/empty_list_widget.dart';

class DuplicateMergePrototypePage extends StatefulWidget {
  static const String route = 'proto_duplicates';

  const DuplicateMergePrototypePage({super.key});

  @override
  State<DuplicateMergePrototypePage> createState() =>
      _DuplicateMergePrototypePageState();
}

class _DuplicateMergePrototypePageState
    extends State<DuplicateMergePrototypePage> {
  static const int _pageSize = 3;

  late List<DuplicateMergeSessionItem> _items;
  DuplicateGroupResolution? _activeFilter = DuplicateGroupResolution.pending;
  String _searchQuery = '';
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _resetMockData();
  }

  void _resetMockData() {
    _items = buildDuplicateMergeMockGroups()
        .map(
          (group) => DuplicateMergeSessionItem(
            group: group,
            targetDeviceCode: group.oldestDeviceCode,
          ),
        )
        .toList();
    _activeFilter = DuplicateGroupResolution.pending;
    _searchQuery = '';
    _currentPage = 0;
  }

  List<DuplicateMergeSessionItem> get _filteredItems {
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    return _items.where((item) {
      if (_activeFilter != null && item.resolution != _activeFilter) {
        return false;
      }
      if (normalizedQuery.isEmpty) return true;

      final group = item.group;
      final matchesHeader =
          group.customerName.toLowerCase().contains(normalizedQuery) ||
          group.deviceSummary.toLowerCase().contains(normalizedQuery);
      final matchesDevice = group.devices.any(
        (d) =>
            d.formattedCode.toLowerCase().contains(normalizedQuery) ||
            (d.label?.toLowerCase().contains(normalizedQuery) ?? false) ||
            (d.serialNumber?.toLowerCase().contains(normalizedQuery) ?? false),
      );
      return matchesHeader || matchesDevice;
    }).toList();
  }

  void _updateItem(
    String groupId,
    DuplicateMergeSessionItem Function(DuplicateMergeSessionItem) updater,
  ) {
    setState(() {
      final index = _items.indexWhere((i) => i.group.id == groupId);
      if (index == -1) return;
      _items[index] = updater(_items[index]);
      _clampPage();
    });
  }

  void _clampPage() {
    final filteredCount = _filteredItems.length;
    final totalPages = filteredCount == 0
        ? 1
        : (filteredCount / _pageSize).ceil();
    if (_currentPage >= totalPages) {
      _currentPage = totalPages - 1;
    }
  }

  void _handleMerge(
    String groupId,
    int targetDeviceCode,
    Set<int> absorbedDeviceCodes,
  ) {
    final index = _items.indexWhere((i) => i.group.id == groupId);
    if (index == -1) return;

    final validation = validateDuplicateMergeSelection(
      group: _items[index].group,
      targetDeviceCode: targetDeviceCode,
      absorbedDeviceCodes: absorbedDeviceCodes,
    );

    if (!validation.isValid) {
      final errorMessage =
          validation.errorMessage ??
          'Erro 409: não foi possível unificar os aparelhos selecionados.';
      _updateItem(
        groupId,
        (current) => current.copyWith(lastMergeError: errorMessage),
      );
      SnackBarUtil().hideCurrent();
      SnackBarUtil().showError(errorMessage);
      return;
    }

    _updateItem(
      groupId,
      (current) => current.copyWith(
        resolution: DuplicateGroupResolution.merged,
        targetDeviceCode: targetDeviceCode,
        absorbedDeviceCodes: absorbedDeviceCodes,
        clearError: true,
      ),
    );
    SnackBarUtil().hideCurrent();
    SnackBarUtil().showSuccess(
      'Grupo unificado em AP-$targetDeviceCode (${absorbedDeviceCodes.length} aparelho(s) absorvido(s)).',
    );
  }

  void _handleSkip(String groupId) {
    _updateItem(
      groupId,
      (current) => current.copyWith(
        resolution: DuplicateGroupResolution.skipped,
        clearError: true,
      ),
    );
    SnackBarUtil().hideCurrent();
    SnackBarUtil().showInfo(
      'Grupo pulado por agora (voltará a aparecer ao recarregar a página).',
    );
  }

  void _handleUndo(String groupId) {
    _updateItem(
      groupId,
      (current) => current.copyWith(
        resolution: DuplicateGroupResolution.pending,
        absorbedDeviceCodes: const {},
        clearError: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _items
        .where((i) => i.resolution == DuplicateGroupResolution.pending)
        .length;
    final mergedCount = _items
        .where((i) => i.resolution == DuplicateGroupResolution.merged)
        .length;
    final skippedCount = _items
        .where((i) => i.resolution == DuplicateGroupResolution.skipped)
        .length;
    final reviewedCount = mergedCount + skippedCount;

    final filtered = _filteredItems;
    final totalPages = filtered.isEmpty
        ? 1
        : (filtered.length / _pageSize).ceil();
    final safePage = _currentPage.clamp(0, totalPages - 1);
    final start = safePage * _pageSize;
    final end = (start + _pageSize).clamp(0, filtered.length);
    final pageItems = filtered.sublist(start, end);

    final allReviewed = pendingCount == 0;

    return Onda2PrototypeScaffold(
      backgroundColor: WsColors.surfaceSubtle,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: WsSpacing.pageMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DuplicateMergeHeader(
                  totalCount: _items.length,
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
                  onResetMock: () => setState(_resetMockData),
                ),
                const SizedBox(height: 20),
                if (pageItems.isEmpty)
                  _EmptyQueueState(
                    allReviewed: allReviewed,
                    mergedCount: mergedCount,
                    skippedCount: skippedCount,
                    hasSearchQuery: _searchQuery.trim().isNotEmpty,
                    onResetMock: () => setState(_resetMockData),
                    onShowAll: () => setState(() {
                      _activeFilter = null;
                      _currentPage = 0;
                    }),
                  )
                else ...[
                  for (var i = 0; i < pageItems.length; i++) ...[
                    if (i > 0) const SizedBox(height: 16),
                    DuplicateGroupCard(
                      key: ValueKey(pageItems[i].group.id),
                      item: pageItems[i],
                      onMergeConfirmed: (target, absorbed) =>
                          _handleMerge(pageItems[i].group.id, target, absorbed),
                      onSkip: () => _handleSkip(pageItems[i].group.id),
                      onUndo: () => _handleUndo(pageItems[i].group.id),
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
                ],
              ],
            ),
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
                identifier: 'proto.duplicates.pagination.previous',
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
                identifier: 'proto.duplicates.pagination.next',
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
  final VoidCallback onResetMock;
  final VoidCallback onShowAll;

  const _EmptyQueueState({
    required this.allReviewed,
    required this.mergedCount,
    required this.skippedCount,
    required this.hasSearchQuery,
    required this.onResetMock,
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
                  identifier: 'proto.duplicates.empty.viewAll',
                  child: OutlinedButton.icon(
                    onPressed: onShowAll,
                    icon: const Icon(Icons.list_alt),
                    label: const Text('Ver histórico revisado'),
                  ),
                ),
                Semantics(
                  identifier: 'proto.duplicates.empty.reset',
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: WsColors.primary,
                      foregroundColor: WsColors.onPrimary,
                    ),
                    onPressed: onResetMock,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Resetar mock do protótipo'),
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
            identifier: 'proto.duplicates.empty.showAll',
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
