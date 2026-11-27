import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/duplicates/duplicate_merge_mock_data.dart';
import 'package:flutter_workshop_front/widgets/ws_search_bar_widget.dart';

class DuplicateMergeHeader extends StatelessWidget {
  final int totalCount;
  final int reviewedCount;
  final int pendingCount;
  final int mergedCount;
  final int skippedCount;
  final DuplicateGroupResolution? activeFilter;
  final ValueChanged<DuplicateGroupResolution?> onFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchClear;
  final VoidCallback onResetMock;

  const DuplicateMergeHeader({
    super.key,
    required this.totalCount,
    required this.reviewedCount,
    required this.pendingCount,
    required this.mergedCount,
    required this.skippedCount,
    required this.activeFilter,
    required this.onFilterChanged,
    required this.onSearchChanged,
    required this.onSearchClear,
    required this.onResetMock,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalCount == 0 ? 0.0 : reviewedCount / totalCount;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.merge_type,
                          color: WsColors.primary,
                          size: 26,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            'Unificação de Aparelhos Duplicados',
                            style: WsTextStyles.h2.copyWith(
                              color: WsColors.dark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: WsColors.primaryLight.withValues(
                              alpha: 0.45,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: WsColors.primaryLight),
                          ),
                          child: Text(
                            'Ferramenta temporária · Higienização',
                            style: WsTextStyles.caption.copyWith(
                              color: WsColors.primaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$reviewedCount de $totalCount grupos revisados nesta sessão · $pendingCount pendentes',
                      style: WsTextStyles.body2.copyWith(
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Semantics(
                identifier: 'proto.duplicates.resetHeader',
                child: OutlinedButton.icon(
                  onPressed: onResetMock,
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: const Text('Resetar sessão'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.grey.shade200,
              valueColor: const AlwaysStoppedAnimation<Color>(WsColors.primary),
            ),
          ),
          const SizedBox(height: 16),
          const _PreservationNoticeBanner(),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 3,
                child: WsSearchBarWidget(
                  labelText: 'Filtrar por cliente, aparelho, modelo ou AP-XXXX',
                  semanticsIdentifier: 'proto.duplicates.search',
                  onChanged: onSearchChanged,
                  onClear: onSearchClear,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 4,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    _FilterChipItem(
                      label: 'Pendentes ($pendingCount)',
                      selected:
                          activeFilter == DuplicateGroupResolution.pending,
                      semanticsId: 'proto.duplicates.filter.pending',
                      onSelected: () =>
                          onFilterChanged(DuplicateGroupResolution.pending),
                    ),
                    _FilterChipItem(
                      label: 'Pulados ($skippedCount)',
                      selected:
                          activeFilter == DuplicateGroupResolution.skipped,
                      semanticsId: 'proto.duplicates.filter.skipped',
                      onSelected: () =>
                          onFilterChanged(DuplicateGroupResolution.skipped),
                    ),
                    _FilterChipItem(
                      label: 'Unificados ($mergedCount)',
                      selected: activeFilter == DuplicateGroupResolution.merged,
                      semanticsId: 'proto.duplicates.filter.merged',
                      onSelected: () =>
                          onFilterChanged(DuplicateGroupResolution.merged),
                    ),
                    _FilterChipItem(
                      label: 'Todos ($totalCount)',
                      selected: activeFilter == null,
                      semanticsId: 'proto.duplicates.filter.all',
                      onSelected: () => onFilterChanged(null),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreservationNoticeBanner extends StatelessWidget {
  const _PreservationNoticeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: WsColors.primaryBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_user_outlined, color: WsColors.primaryDark),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: WsTextStyles.body2.copyWith(color: WsColors.primaryDark),
                children: const [
                  TextSpan(
                    text: 'Garantia de integridade: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(
                    text:
                        'todas as OS, problemas, orçamentos e pagamentos são preservados intactos ao unificar — apenas agrupados sob o mesmo aparelho físico AP-XXXX.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final String semanticsId;
  final VoidCallback onSelected;

  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.semanticsId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsId,
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
        selectedColor: WsColors.primaryLight.withValues(alpha: 0.55),
        labelStyle: WsTextStyles.body2.copyWith(
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          color: selected ? WsColors.primaryDark : WsColors.dark,
        ),
      ),
    );
  }
}
