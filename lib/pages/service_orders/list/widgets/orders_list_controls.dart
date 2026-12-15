import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/debouncer.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_filter_panel.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_quick_filters_bar.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Botão "Nova OS" do cabeçalho largo (no compacto o botão vira FAB).
class OrdersListNewOrderButton extends StatelessWidget {
  final VoidCallback onPressed;

  const OrdersListNewOrderButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'ordersList.newOrderButton',
      button: true,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: const Icon(Symbols.add),
        label: const Text('Nova OS'),
      ),
    );
  }
}

/// Botão "Filtros avançados". No modo compacto vira a pílula "Filtros" do
/// Stitch O1; o rótulo acessível continua "Filtros avançados (n)".
class OrdersListAdvancedFiltersButton extends StatelessWidget {
  final int filtersApplied;
  final VoidCallback onPressed;
  final bool compact;

  const OrdersListAdvancedFiltersButton({
    super.key,
    required this.filtersApplied,
    required this.onPressed,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = filtersApplied > 0
        ? 'Filtros avançados ($filtersApplied)'
        : 'Filtros avançados';

    if (!compact) {
      return Semantics(
        identifier: 'ordersList.advancedButton',
        child: OutlinedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Symbols.tune, size: 18),
          label: Text(label),
        ),
      );
    }

    return Semantics(
      identifier: 'ordersList.advancedButton',
      label: label,
      button: true,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Tooltip(
          message: 'Filtros avançados',
          child: WsTouchTarget(
            child: Material(
              color: WsColors.surface,
              shape: const StadiumBorder(
                side: BorderSide(color: WsColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                mouseCursor: SystemMouseCursors.click,
                onTap: onPressed,
                hoverColor: WsColors.surfaceContainerLow,
                splashColor: WsColors.primaryOverlay,
                highlightColor: WsColors.primaryOverlay,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 32),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        const Icon(
                          Symbols.tune,
                          size: 16,
                          color: WsColors.textMuted,
                        ),
                        Text(
                          'Filtros',
                          style: WsTextStyles.bodySm.copyWith(
                            fontWeight: FontWeight.w500,
                            color: WsColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Campo de busca da lista. A chave [GlobalKey] fica com quem a usa, para o
/// texto e o foco sobreviverem à troca entre o layout largo e o compacto.
///
/// Sem a etiqueta de interpretação da busca (decisão do redesign): o campo
/// mostra só o texto digitado e a dica.
class OrdersListSearchField extends StatefulWidget {
  final String query;
  final ValueChanged<String> onChanged;

  /// Foco da busca, para a página focar o campo (ex.: "Buscar manualmente").
  final FocusNode? focusNode;

  /// Densidade compacta do celular (Stitch O1: campo branco, 13px).
  final bool compact;

  const OrdersListSearchField({
    super.key,
    required this.query,
    required this.onChanged,
    this.focusNode,
    this.compact = false,
  });

  @override
  State<OrdersListSearchField> createState() => _OrdersListSearchFieldState();
}

class _OrdersListSearchFieldState extends State<OrdersListSearchField> {
  static const _semanticsId = 'ordersList.search';

  late final TextEditingController _controller;
  late final Debouncer _debouncer = Debouncer(milliseconds: 300);
  FocusNode? _ownFocusNode;
  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.query);
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant OrdersListSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode == widget.focusNode) return;
    (oldWidget.focusNode ?? _ownFocusNode)?.removeListener(_onFocusChange);
    _focusNode.addListener(_onFocusChange);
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
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final hasFocus = _focusNode.hasFocus;
    final hasText = _controller.text.isNotEmpty;
    final compact = widget.compact;
    final textStyle = (compact ? WsTextStyles.bodySm : WsTextStyles.bodyMd)
        .copyWith(color: WsColors.textPrimary);
    final hintStyle = (compact ? WsTextStyles.bodySm : WsTextStyles.bodyMd)
        .copyWith(color: WsColors.textMuted);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(left: compact ? 12 : 14, right: 4),
      decoration: BoxDecoration(
        color: compact
            ? WsColors.surface
            : hasFocus
            ? WsColors.surface
            : WsColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(
          color: hasFocus ? WsColors.primary : WsColors.border,
          width: hasFocus ? 1.5 : 1,
        ),
      ),
      child: Row(
        spacing: compact ? 8 : 10,
        children: [
          Icon(
            Symbols.search,
            size: compact ? 18 : 20,
            color: WsColors.textMuted,
          ),
          Expanded(
            child: Semantics(
              identifier: _semanticsId,
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                style: textStyle,
                textInputAction: TextInputAction.search,
                onChanged: (value) {
                  _debouncer.run(() => widget.onChanged(value));
                  setState(() {});
                },
                decoration: InputDecoration(
                  hintText:
                      'Buscar por AP/OS, cliente, CPF/CNPJ, telefone, tipo ou marca',
                  hintStyle: hintStyle,
                  hintMaxLines: compact ? 1 : null,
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
            const SizedBox(width: 8),
        ],
      ),
    );
  }
}

/// Linha de filtros rápidos + "Filtros avançados". No compacto rola na
/// horizontal, de borda a borda.
class OrdersListFilterRow extends StatelessWidget {
  final OrdersListFilterState state;
  final bool compact;
  final VoidCallback onToggleOnlyOpen;
  final VoidCallback onToggleUrgency;
  final VoidCallback onToggleRevision;
  final VoidCallback onOpenAdvanced;

  const OrdersListFilterRow({
    super.key,
    required this.state,
    required this.compact,
    required this.onToggleOnlyOpen,
    required this.onToggleUrgency,
    required this.onToggleRevision,
    required this.onOpenAdvanced,
  });

  @override
  Widget build(BuildContext context) {
    final quickBar = OrdersListQuickFiltersBar(
      onlyOpenActive: state.isOpenPresetActive,
      onlyUrgencyActive: state.onlyUrgency,
      onlyRevisionActive: state.onlyRevision,
      onToggleOnlyOpen: onToggleOnlyOpen,
      onToggleUrgency: onToggleUrgency,
      onToggleRevision: onToggleRevision,
      compact: compact,
    );
    final advanced = OrdersListAdvancedFiltersButton(
      filtersApplied: state.filtersApplied,
      onPressed: onOpenAdvanced,
      compact: compact,
    );

    if (compact) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [quickBar, const SizedBox(width: 8), advanced]),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [quickBar, advanced],
      ),
    );
  }
}

/// Contagem e ordenação no desktop; no compacto do celular a contagem fica
/// acima das pílulas de ordenação, que rolam na horizontal.
class OrdersListCountAndSortRow extends StatelessWidget {
  final bool compact;
  final String countLabel;
  final Widget sortPills;

  const OrdersListCountAndSortRow({
    super.key,
    required this.compact,
    required this.countLabel,
    required this.sortPills,
  });

  @override
  Widget build(BuildContext context) {
    if (!compact) {
      return SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _WideCountLabel(label: countLabel),
            sortPills,
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          _CompactCountLabel(label: countLabel),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: sortPills,
          ),
        ],
      ),
    );
  }
}

class _CompactCountLabel extends StatelessWidget {
  final String label;

  const _CompactCountLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final match = RegExp(r'^(\d+)( OS)$').firstMatch(label);
    if (match == null) {
      return Text(
        label,
        style: WsTextStyles.bodySm.copyWith(
          fontWeight: FontWeight.w500,
          color: WsColors.textSecondary,
        ),
      );
    }
    final numberStyle = WsTextStyles.bodySm.copyWith(
      fontWeight: FontWeight.w600,
      color: WsColors.textPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final suffixStyle = WsTextStyles.bodySm.copyWith(
      fontWeight: FontWeight.w500,
      color: WsColors.textSecondary,
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: match.group(1), style: numberStyle),
          TextSpan(text: match.group(2), style: suffixStyle),
        ],
      ),
      semanticsLabel: label,
    );
  }
}

class _WideCountLabel extends StatelessWidget {
  final String label;

  const _WideCountLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    const prefix = 'OS encontradas: ';
    final baseStyle = WsTextStyles.bodySm.copyWith(
      fontWeight: FontWeight.w500,
      color: WsColors.textSecondary,
    );
    if (label.startsWith(prefix)) {
      final total = label.substring(prefix.length);
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(text: prefix, style: baseStyle),
            TextSpan(
              text: total,
              style: baseStyle.copyWith(
                fontWeight: FontWeight.w600,
                color: WsColors.textPrimary,
              ),
            ),
          ],
        ),
        semanticsLabel: label,
      );
    }
    return Text(label, style: baseStyle);
  }
}
