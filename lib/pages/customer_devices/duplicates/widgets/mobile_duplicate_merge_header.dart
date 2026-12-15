import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/debouncer.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/widgets/duplicate_merge_header.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Cabeçalho compacto da Unificação de Duplicados no celular (`< 800px`).
///
/// Segue o arranjo da tela mobile do Stitch: card de progresso/integridade,
/// busca em largura total e pílulas de filtro com rolagem horizontal.
class MobileDuplicateMergeHeader extends StatelessWidget {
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
  final String searchQuery;

  const MobileDuplicateMergeHeader({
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MobileTopBar(onReload: onReload),
        const SizedBox(height: 12),
        _MobileProgressCard(
          totalCount: totalCount,
          reviewedCount: reviewedCount,
          pendingCount: pendingCount,
          progress: progress,
        ),
        const SizedBox(height: 20),
        _MobileSearchField(
          query: searchQuery,
          onChanged: onSearchChanged,
          onClear: onSearchClear,
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            spacing: 8,
            children: [
              _MobileFilterPill(
                label: 'Pendentes ($pendingCount)',
                selected: activeFilter == DuplicateGroupResolution.pending,
                semanticsId: 'duplicates.filter.pending',
                showCheckIcon: true,
                onSelected: () =>
                    onFilterChanged(DuplicateGroupResolution.pending),
              ),
              _MobileFilterPill(
                label: 'Pulados na sessão ($skippedCount)',
                selected: activeFilter == DuplicateGroupResolution.skipped,
                semanticsId: 'duplicates.filter.skipped',
                onSelected: () =>
                    onFilterChanged(DuplicateGroupResolution.skipped),
              ),
              _MobileFilterPill(
                label: 'Unificados ($mergedCount)',
                selected: activeFilter == DuplicateGroupResolution.merged,
                semanticsId: 'duplicates.filter.merged',
                onSelected: () =>
                    onFilterChanged(DuplicateGroupResolution.merged),
              ),
              _MobileFilterPill(
                label: 'Todos ($totalCount)',
                selected: activeFilter == null,
                semanticsId: 'duplicates.filter.all',
                onSelected: () => onFilterChanged(null),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MobileTopBar extends StatelessWidget {
  final VoidCallback onReload;

  const _MobileTopBar({required this.onReload});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      spacing: 8,
      children: [
        Expanded(
          child: Text(
            'Unificação de Aparelhos Duplicados',
            style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
          ),
        ),
        Semantics(
          identifier: 'duplicates.reloadHeader',
          button: true,
          child: Tooltip(
            message: 'Reexibe itens pulados nesta sessão e recarrega a lista',
            child: IconButton(
              onPressed: onReload,
              icon: const Icon(Symbols.refresh, size: 20),
              style: IconButton.styleFrom(
                fixedSize: const Size(44, 44),
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
                foregroundColor: WsColors.textSecondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(WsRadius.sm),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MobileProgressCard extends StatelessWidget {
  final int totalCount;
  final int reviewedCount;
  final int pendingCount;
  final double progress;

  const _MobileProgressCard({
    required this.totalCount,
    required this.reviewedCount,
    required this.pendingCount,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return WsCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: WsColors.primaryTint,
                borderRadius: BorderRadius.circular(WsRadius.pill),
              ),
              child: Text(
                'Ferramenta temporária · Higienização',
                style: WsTextStyles.labelMd.copyWith(color: WsColors.primary),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                '$reviewedCount de $totalCount grupos revisados nesta sessão · $pendingCount pendentes',
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textPrimary,
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(WsRadius.pill),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: WsColors.surfaceContainerLow,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    WsColors.primary,
                  ),
                ),
              ),
              Text(
                'Grupos pulados valem apenas nesta sessão e voltam a aparecer ao recarregar a página.',
                style: WsTextStyles.bodySm.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: WsColors.primaryTint,
              borderRadius: BorderRadius.circular(WsRadius.md),
              border: Border.all(
                color: WsColors.primary.withValues(alpha: 0.20),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Symbols.verified_user,
                    size: 18,
                    color: WsColors.primary,
                  ),
                ),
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
          ),
        ],
      ),
    );
  }
}

class _MobileSearchField extends StatefulWidget {
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _MobileSearchField({
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  @override
  State<_MobileSearchField> createState() => _MobileSearchFieldState();
}

class _MobileSearchFieldState extends State<_MobileSearchField> {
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
  void didUpdateWidget(covariant _MobileSearchField oldWidget) {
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
      height: 44,
      decoration: BoxDecoration(
        color: WsColors.surface,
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

class _MobileFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final String semanticsId;
  final bool showCheckIcon;
  final VoidCallback onSelected;

  const _MobileFilterPill({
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
          onTap: onSelected,
          hoverColor: selected
              ? WsColors.primaryOverlay
              : WsColors.surfaceContainerLow,
          splashColor: WsColors.primaryOverlay,
          highlightColor: WsColors.primaryOverlay,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (showCheckIcon && selected)
                  const Icon(Symbols.check, size: 16, color: WsColors.primary),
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
