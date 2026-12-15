import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/debouncer.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';

enum DuplicateGroupResolution { pending, merged, skipped }

/// Card superior de controles da Unificação de Aparelhos Duplicados:
/// título + recarregar, progresso da sessão, aviso de integridade, busca e
/// filtros por estado da sessão.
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
  final VoidCallback onReload;

  /// Texto atual da busca; quando o pai limpa (recarregar / mostrar todos), o
  /// campo acompanha.
  final String searchQuery;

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
    required this.onReload,
    this.searchQuery = '',
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalCount == 0 ? 0.0 : reviewedCount / totalCount;
    final compact = MediaQuery.sizeOf(context).width < 640;

    return WsCard(
      padding: EdgeInsets.all(compact ? 20 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HeaderTopRow(onReload: onReload),
          const SizedBox(height: 20),
          _ProgressSection(
            reviewedCount: reviewedCount,
            totalCount: totalCount,
            pendingCount: pendingCount,
            progress: progress,
          ),
          const SizedBox(height: 20),
          const _PreservationNoticeBanner(),
          const SizedBox(height: 20),
          _SearchAndFilters(
            searchQuery: searchQuery,
            onSearchChanged: onSearchChanged,
            onSearchClear: onSearchClear,
            activeFilter: activeFilter,
            onFilterChanged: onFilterChanged,
            pendingCount: pendingCount,
            skippedCount: skippedCount,
            mergedCount: mergedCount,
            totalCount: totalCount,
          ),
        ],
      ),
    );
  }
}

class _HeaderTopRow extends StatelessWidget {
  final VoidCallback onReload;

  const _HeaderTopRow({required this.onReload});

  @override
  Widget build(BuildContext context) {
    final titleBlock = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: WsColors.primaryTint,
            borderRadius: BorderRadius.circular(WsRadius.sm),
          ),
          child: const Icon(Symbols.merge, size: 20, color: WsColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              Text(
                'Unificação de Aparelhos Duplicados',
                style: WsTextStyles.displaySm.copyWith(
                  color: WsColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: WsColors.primaryTint,
                  borderRadius: BorderRadius.circular(WsRadius.pill),
                ),
                child: Text(
                  'Ferramenta temporária · Higienização',
                  style: WsTextStyles.labelMd.copyWith(color: WsColors.primary),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final reloadButton = Semantics(
      identifier: 'duplicates.reloadHeader',
      button: true,
      child: Tooltip(
        message: 'Reexibe itens pulados nesta sessão e recarrega a lista',
        child: OutlinedButton.icon(
          onPressed: onReload,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
          icon: const Icon(
            Symbols.refresh,
            size: 16,
            color: WsColors.textMuted,
          ),
          label: const Text('Recarregar fila'),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              titleBlock,
              Align(alignment: Alignment.centerLeft, child: reloadButton),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 16,
          children: [
            Expanded(child: titleBlock),
            reloadButton,
          ],
        );
      },
    );
  }
}

class _ProgressSection extends StatelessWidget {
  final int reviewedCount;
  final int totalCount;
  final int pendingCount;
  final double progress;

  const _ProgressSection({
    required this.reviewedCount,
    required this.totalCount,
    required this.pendingCount,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$reviewedCount de $totalCount grupos revisados nesta sessão · $pendingCount pendentes',
          style: WsTextStyles.bodySm.copyWith(
            color: WsColors.textPrimary,
            fontWeight: FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Grupos pulados valem apenas nesta sessão e voltam a aparecer ao recarregar a página.',
          style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(WsRadius.pill),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: WsColors.surfaceContainerLow,
            valueColor: const AlwaysStoppedAnimation<Color>(WsColors.primary),
          ),
        ),
      ],
    );
  }
}

class _PreservationNoticeBanner extends StatelessWidget {
  const _PreservationNoticeBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: WsColors.primaryTint,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.primary.withValues(alpha: 0.20)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Symbols.verified_user,
              size: 18,
              color: WsColors.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textPrimary,
                ),
                children: const [
                  TextSpan(
                    text: 'Garantia de integridade: ',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(
                    text:
                        'todas as OS, problemas, orçamentos e pagamentos são preservados intactos ao unificar — apenas agrupados sob o mesmo aparelho físico ',
                  ),
                  TextSpan(
                    text: 'AP-XXXX',
                    style: TextStyle(
                      fontFamily: WsFonts.mono,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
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

class _SearchAndFilters extends StatelessWidget {
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchClear;
  final DuplicateGroupResolution? activeFilter;
  final ValueChanged<DuplicateGroupResolution?> onFilterChanged;
  final int pendingCount;
  final int skippedCount;
  final int mergedCount;
  final int totalCount;

  const _SearchAndFilters({
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onSearchClear,
    required this.activeFilter,
    required this.onFilterChanged,
    required this.pendingCount,
    required this.skippedCount,
    required this.mergedCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;
        final wide = available >= 960;
        final searchWidth = wide
            ? math.min(448.0, available * 0.42)
            : math.min(448.0, available);

        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: searchWidth,
              child: _DuplicatesSearchField(
                query: searchQuery,
                onChanged: onSearchChanged,
                onClear: onSearchClear,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterPill(
                  label: 'Pendentes ($pendingCount)',
                  selected: activeFilter == DuplicateGroupResolution.pending,
                  semanticsId: 'duplicates.filter.pending',
                  showCheckIcon: true,
                  onSelected: () =>
                      onFilterChanged(DuplicateGroupResolution.pending),
                ),
                _FilterPill(
                  label: 'Pulados na sessão ($skippedCount)',
                  selected: activeFilter == DuplicateGroupResolution.skipped,
                  semanticsId: 'duplicates.filter.skipped',
                  onSelected: () =>
                      onFilterChanged(DuplicateGroupResolution.skipped),
                ),
                _FilterPill(
                  label: 'Unificados ($mergedCount)',
                  selected: activeFilter == DuplicateGroupResolution.merged,
                  semanticsId: 'duplicates.filter.merged',
                  onSelected: () =>
                      onFilterChanged(DuplicateGroupResolution.merged),
                ),
                _FilterPill(
                  label: 'Todos ($totalCount)',
                  selected: activeFilter == null,
                  semanticsId: 'duplicates.filter.all',
                  onSelected: () => onFilterChanged(null),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _DuplicatesSearchField extends StatefulWidget {
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _DuplicatesSearchField({
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  @override
  State<_DuplicatesSearchField> createState() => _DuplicatesSearchFieldState();
}

class _DuplicatesSearchFieldState extends State<_DuplicatesSearchField> {
  static const _semanticsId = 'duplicates.search';

  late final TextEditingController _controller;
  late final Debouncer _debouncer = Debouncer(milliseconds: 300);
  FocusNode? _ownFocusNode;
  FocusNode get _focusNode => _ownFocusNode ??= FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.query);
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant _DuplicatesSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query && widget.query != _controller.text) {
      _debouncer.cancel();
      _controller.value = TextEditingValue(
        text: widget.query,
        selection: TextSelection.collapsed(offset: widget.query.length),
      );
    }
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _debouncer.cancel();
    _focusNode.removeListener(_onFocusChange);
    _ownFocusNode?.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleClear() {
    _debouncer.cancel();
    _controller.clear();
    setState(() {});
    widget.onClear();
  }

  @override
  Widget build(BuildContext context) {
    final hasFocus = _focusNode.hasFocus;
    final hasText = _controller.text.isNotEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: hasFocus ? WsColors.surface : WsColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(
          color: hasFocus ? WsColors.primary : WsColors.border,
          width: hasFocus ? 1.5 : 1,
        ),
        boxShadow: hasFocus
            ? [
                BoxShadow(
                  color: WsColors.primary.withValues(alpha: 0.15),
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 14, right: 10),
            child: Icon(Symbols.search, size: 20, color: WsColors.textMuted),
          ),
          Expanded(
            child: Semantics(
              identifier: _semanticsId,
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textPrimary,
                ),
                textInputAction: TextInputAction.search,
                onChanged: (value) {
                  _debouncer.run(() => widget.onChanged(value));
                  setState(() {});
                },
                decoration: InputDecoration(
                  hintText: 'Filtrar por cliente, aparelho, modelo ou AP-XXXX',
                  hintStyle: WsTextStyles.bodySm.copyWith(
                    color: WsColors.textMuted,
                  ),
                  filled: false,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          if (hasText)
            Semantics(
              identifier: '$_semanticsId.clear',
              child: IconButton(
                onPressed: _handleClear,
                icon: const Icon(Symbols.close, size: 18),
                color: WsColors.textMuted,
                tooltip: 'Limpar busca',
                visualDensity: VisualDensity.compact,
              ),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final String semanticsId;
  final bool showCheckIcon;
  final VoidCallback onSelected;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.semanticsId,
    this.showCheckIcon = false,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? WsColors.primary : WsColors.textSecondary;
    return Semantics(
      identifier: semanticsId,
      button: true,
      selected: selected,
      child: Material(
        color: selected ? WsColors.primaryTint : WsColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected
                ? WsColors.primary.withValues(alpha: 0.25)
                : WsColors.border,
          ),
        ),
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onSelected,
          hoverColor: selected
              ? WsColors.primaryOverlay
              : WsColors.surfaceContainerLow,
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (showCheckIcon && selected)
                  const Icon(Symbols.check, size: 14, color: WsColors.primary),
                Text(
                  label,
                  style: WsTextStyles.labelMd.copyWith(
                    color: foreground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
