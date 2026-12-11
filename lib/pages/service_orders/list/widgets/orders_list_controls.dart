import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/search/order_search_token.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_filter_panel.dart';
import 'package:flutter_workshop_front/pages/service_orders/list/widgets/orders_list_quick_filters_bar.dart';
import 'package:flutter_workshop_front/widgets/ws_search_bar_widget.dart';

/// Botão "Nova OS" do cabeçalho (largo e compacto).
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
        icon: const Icon(Icons.add),
        label: const Text('Nova OS'),
      ),
    );
  }
}

/// Botão "Filtros avançados". No modo compacto é uma pílula só com ícone e
/// contagem; o rótulo acessível continua "Filtros avançados (n)".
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
          icon: const Icon(Icons.tune, size: 18),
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
          child: OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(40, 34),
              padding: EdgeInsets.zero,
              shape: const StadiumBorder(),
            ),
            child: Badge.count(
              count: filtersApplied,
              isLabelVisible: filtersApplied > 0,
              offset: const Offset(14, -8),
              child: const Icon(Icons.tune, size: 18),
            ),
          ),
        ),
      ),
    );
  }
}

/// Campo de busca da lista. A chave [GlobalKey] fica com quem a usa, para o
/// texto e o foco sobreviverem à troca entre o layout largo e o compacto.
class OrdersListSearchField extends StatelessWidget {
  final String query;
  final ValueChanged<String> onChanged;

  /// Foco da busca, para a página focar o campo (ex.: "Buscar manualmente").
  final FocusNode? focusNode;

  const OrdersListSearchField({
    super.key,
    required this.query,
    required this.onChanged,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final (badgeLabel, badgeBg, badgeBorder, badgeText) = _searchBadgeProps(
      ParsedOrderSearchToken.parse(query),
    );
    return WsSearchBarWidget(
      labelText: 'Buscar por AP/OS, cliente, CPF/CNPJ, telefone, tipo ou marca',
      semanticsIdentifier: 'ordersList.search',
      focusNode: focusNode,
      badgeLabel: badgeLabel,
      badgeBackgroundColor: badgeBg ?? WsColors.primaryTint,
      badgeBorderColor: badgeBorder ?? WsColors.primaryBorder,
      badgeTextColor: badgeText ?? WsColors.primaryDark,
      onChanged: onChanged,
      onClear: () => onChanged(''),
    );
  }
}

(String?, Color?, Color?, Color?) _searchBadgeProps(
  ParsedOrderSearchToken token,
) {
  return switch (token.kind) {
    OrderSearchTokenKind.physicalDevice => (
      'Aparelho ${token.normalizedLabel}',
      WsColors.primaryTint,
      WsColors.primaryBorder,
      WsColors.primaryDark,
    ),
    OrderSearchTokenKind.serviceOrder => (
      token.normalizedLabel,
      Colors.teal.shade50,
      Colors.teal.shade200,
      Colors.teal.shade900,
    ),
    OrderSearchTokenKind.phone => (
      'Telefone ${token.normalizedLabel}',
      null,
      null,
      null,
    ),
    OrderSearchTokenKind.phoneOrCpf => ('Telefone ou CPF', null, null, null),
    OrderSearchTokenKind.cnpj => (
      'CNPJ ${token.normalizedLabel}',
      null,
      null,
      null,
    ),
    OrderSearchTokenKind.none ||
    OrderSearchTokenKind.general => (null, null, null, null),
  };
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
        child: Row(children: [advanced, const SizedBox(width: 8), quickBar]),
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

/// Contagem à esquerda e ordenação à direita. No compacto, se não couber,
/// a linha rola na horizontal; se sobrar espaço, a ordenação fica à direita.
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
    final count = Text(
      countLabel,
      style: WsTextStyles.bodySmall.copyWith(
        fontWeight: FontWeight.w600,
        color: WsColors.textPrimary,
      ),
    );

    if (!compact) {
      return SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [count, sortPills],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth - 32),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 12,
            children: [count, sortPills],
          ),
        ),
      ),
    );
  }
}
