import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_date_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';
import 'package:flutter_workshop_front/widgets/form_fields/searchable_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/switch_form_field.dart';
import 'package:material_symbols_icons/symbols.dart';

class OrdersListFilterState {
  final bool onlyOpen;
  final bool onlyRevision;
  final bool onlyUrgency;
  final Set<StatusEnum> selectedStatuses;
  final Set<String> selectedTypes;
  final Set<String> selectedBrands;
  final DateTime? initialEntryDate;
  final DateTime? finalEntryDate;
  final DateTime? initialDepartureDate;
  final DateTime? finalDepartureDate;

  /// Alerta operacional ativo (`alert=READY_AWAITING_PICKUP`,
  /// `alert=WITHOUT_CONTACT` ou `alert=NEEDS_ATTENTION`), aplicado pela Home.
  final ServiceOrderAlert? alert;

  const OrdersListFilterState({
    this.onlyOpen = false,
    this.onlyRevision = false,
    this.onlyUrgency = false,
    this.selectedStatuses = const {},
    this.selectedTypes = const {},
    this.selectedBrands = const {},
    this.initialEntryDate,
    this.finalEntryDate,
    this.initialDepartureDate,
    this.finalDepartureDate,
    this.alert,
  });

  static final Set<StatusEnum> openStatuses = StatusEnum.openValues.toSet();

  bool get isOpenPresetActive =>
      onlyOpen &&
      selectedStatuses.length == openStatuses.length &&
      selectedStatuses.containsAll(openStatuses);

  bool get hasActiveFilters =>
      alert != null ||
      isOpenPresetActive ||
      onlyUrgency ||
      onlyRevision ||
      selectedStatuses.isNotEmpty ||
      selectedTypes.isNotEmpty ||
      selectedBrands.isNotEmpty ||
      initialEntryDate != null ||
      finalEntryDate != null ||
      initialDepartureDate != null ||
      finalDepartureDate != null;

  int get filtersApplied {
    var count = 0;
    if (onlyRevision) count++;
    if (onlyUrgency) count++;
    if (isOpenPresetActive) {
      count++;
    } else if (selectedStatuses.isNotEmpty) {
      count += selectedStatuses.length;
    }
    count += selectedTypes.length;
    count += selectedBrands.length;
    if (initialEntryDate != null || finalEntryDate != null) count++;
    if (initialDepartureDate != null || finalDepartureDate != null) count++;
    return count;
  }
}

/// Uma etiqueta por filtro ativo (removível) + "Limpar filtros" para todos.
class SelectedFiltersStrip extends StatelessWidget {
  final OrdersListFilterState state;
  final ValueChanged<String> onRemoveType;
  final ValueChanged<String> onRemoveBrand;
  final ValueChanged<StatusEnum> onRemoveStatus;
  final VoidCallback onRemoveAlert;
  final VoidCallback onRemoveOnlyOpen;
  final VoidCallback onRemoveUrgency;
  final VoidCallback onRemoveRevision;
  final VoidCallback onClearDates;
  final VoidCallback onClearDepartureDates;
  final VoidCallback onClearAll;

  const SelectedFiltersStrip({
    super.key,
    required this.state,
    required this.onRemoveType,
    required this.onRemoveBrand,
    required this.onRemoveStatus,
    required this.onRemoveAlert,
    required this.onRemoveOnlyOpen,
    required this.onRemoveUrgency,
    required this.onRemoveRevision,
    required this.onClearDates,
    required this.onClearDepartureDates,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    if (!state.hasActiveFilters) return const SizedBox.shrink();

    final hasDateRange =
        state.initialEntryDate != null || state.finalEntryDate != null;
    final dateText = [
      if (state.initialEntryDate != null)
        BrFormat.date(state.initialEntryDate!),
      if (state.finalEntryDate != null) BrFormat.date(state.finalEntryDate!),
    ].join(' - ');
    final hasDepartureRange =
        state.initialDepartureDate != null || state.finalDepartureDate != null;
    final departureDateText = [
      if (state.initialDepartureDate != null)
        BrFormat.date(state.initialDepartureDate!),
      if (state.finalDepartureDate != null)
        BrFormat.date(state.finalDepartureDate!),
    ].join(' – ');

    return Wrap(
      spacing: 10,
      runSpacing: WsTouchTarget.isMobile(context) ? 0 : 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'Filtros ativos:',
          style: WsTextStyles.labelMd.copyWith(color: WsColors.textMuted),
        ),
        if (state.alert case final alert?)
          _ActiveFilterChip(
            semanticsId: 'ordersList.alertFilterChip',
            label: 'Alerta: ${alert.label}',
            leadingIcon: Symbols.schedule,
            background: WsColors.warningTint,
            borderColor: WsColors.warning.withValues(alpha: 0.25),
            foreground: WsColors.warning,
            onRemove: onRemoveAlert,
          ),
        if (state.isOpenPresetActive)
          _ActiveFilterChip(
            semanticsId: 'ordersList.activeFilter.onlyOpen',
            label: 'Apenas OS abertas',
            dotColor: WsColors.primary,
            onRemove: onRemoveOnlyOpen,
          )
        else
          for (final status in state.selectedStatuses)
            _ActiveFilterChip(
              semanticsId: 'ordersList.activeFilter.status.${status.dbName}',
              label: 'Status: ${status.displayName}',
              dotColor: WsStatusBadge.colorsFor(status).foreground,
              onRemove: () => onRemoveStatus(status),
            ),
        if (state.onlyUrgency)
          _ActiveFilterChip(
            semanticsId: 'ordersList.activeFilter.urgency',
            label: 'Urgentes',
            dotColor: WsColors.danger,
            onRemove: onRemoveUrgency,
          ),
        if (state.onlyRevision)
          _ActiveFilterChip(
            semanticsId: 'ordersList.activeFilter.revision',
            label: 'Em revisão',
            dotColor: WsColors.violet,
            onRemove: onRemoveRevision,
          ),
        for (final type in state.selectedTypes)
          _ActiveFilterChip(
            semanticsId: 'ordersList.activeFilter.type.$type',
            label: 'Tipo: $type',
            onRemove: () => onRemoveType(type),
          ),
        for (final brand in state.selectedBrands)
          _ActiveFilterChip(
            semanticsId: 'ordersList.activeFilter.brand.$brand',
            label: 'Marca: $brand',
            onRemove: () => onRemoveBrand(brand),
          ),
        if (hasDateRange)
          _ActiveFilterChip(
            semanticsId: 'ordersList.activeFilter.entryDate',
            label: 'Entrada: $dateText',
            onRemove: onClearDates,
          ),
        if (hasDepartureRange)
          _ActiveFilterChip(
            semanticsId: 'ordersList.activeFilter.departureDate',
            label: 'Encerramento: $departureDateText',
            onRemove: onClearDepartureDates,
          ),
        Semantics(
          identifier: 'ordersList.strip.clearAll',
          button: true,
          child: TextButton(
            onPressed: onClearAll,
            style:
                TextButton.styleFrom(
                      foregroundColor: WsColors.textSecondary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: WsTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    )
                    .copyWith(
                      foregroundColor: WidgetStateProperty.resolveWith((
                        states,
                      ) {
                        if (states.contains(WidgetState.hovered) ||
                            states.contains(WidgetState.pressed) ||
                            states.contains(WidgetState.focused)) {
                          return WsColors.primary;
                        }
                        return WsColors.textSecondary;
                      }),
                    )
                    .touchSafe(context),
            child: const Text('Limpar filtros'),
          ),
        ),
      ],
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  final String semanticsId;
  final String label;
  final Color? dotColor;
  final IconData? leadingIcon;
  final Color? background;
  final Color? borderColor;
  final Color? foreground;
  final VoidCallback onRemove;

  const _ActiveFilterChip({
    required this.semanticsId,
    required this.label,
    this.dotColor,
    this.leadingIcon,
    this.background,
    this.borderColor,
    this.foreground,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final labelColor = foreground ?? WsColors.textPrimary;
    final closeIcon = Icon(
      Symbols.close,
      size: 14,
      color: foreground ?? WsColors.textMuted,
    );
    final isMobile = WsTouchTarget.isMobile(context);

    Widget removeButton(Widget child) => Semantics(
      identifier: '$semanticsId.remove',
      button: true,
      label: 'Remover filtro $label',
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: onRemove,
        borderRadius: BorderRadius.circular(WsRadius.pill),
        child: child,
      ),
    );

    final chip = Container(
      padding: const EdgeInsets.fromLTRB(10, 4, 4, 4),
      decoration: BoxDecoration(
        color: background ?? WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.pill),
        border: Border.all(color: borderColor ?? WsColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (dotColor != null)
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          if (leadingIcon != null)
            Icon(leadingIcon, size: 14, color: labelColor),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.labelMd.copyWith(color: labelColor),
            ),
          ),
          if (isMobile)
            Padding(padding: const EdgeInsets.all(3), child: closeIcon)
          else
            removeButton(
              Padding(padding: const EdgeInsets.all(3), child: closeIcon),
            ),
        ],
      ),
    );

    return Semantics(
      identifier: semanticsId,
      container: true,
      child: isMobile
          // Alvo de 44×44 sobre a ponta direita, sem engordar o chip.
          ? Stack(
              alignment: AlignmentDirectional.centerEnd,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: chip,
                ),
                PositionedDirectional(
                  end: 0,
                  top: 0,
                  bottom: 0,
                  width: WsTouchTarget.minSize,
                  child: removeButton(const SizedBox.expand()),
                ),
              ],
            )
          : chip,
    );
  }
}

/// Cabeçalho, contagem e corpo do side-sheet de filtros avançados.
class OrdersListFiltersSheet extends StatelessWidget {
  final OrdersListFilterState state;
  final List<String> availableTypes;
  final List<String> availableBrands;
  final VoidCallback onClose;
  final VoidCallback onClearFilters;
  final ValueChanged<bool> onOnlyOpenChanged;
  final ValueChanged<bool> onOnlyUrgencyChanged;
  final ValueChanged<bool> onOnlyRevisionChanged;
  final ValueChanged<StatusEnum> onStatusToggled;
  final ValueChanged<String> onTypeToggled;
  final ValueChanged<String> onBrandToggled;
  final void Function(DateTime? start, DateTime? end) onDateRangeChanged;

  /// No celular o painel lateral vira bottom sheet (alça, raios e paddings
  /// do Stitch O1).
  final bool bottomSheet;

  const OrdersListFiltersSheet({
    super.key,
    required this.state,
    required this.availableTypes,
    required this.availableBrands,
    required this.onClose,
    required this.onClearFilters,
    required this.onOnlyOpenChanged,
    required this.onOnlyUrgencyChanged,
    required this.onOnlyRevisionChanged,
    required this.onStatusToggled,
    required this.onTypeToggled,
    required this.onBrandToggled,
    required this.onDateRangeChanged,
    this.bottomSheet = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bottomSheet)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 4),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: WsColors.borderStrong,
                  borderRadius: BorderRadius.circular(WsRadius.pill),
                ),
              ),
            ),
          ),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: bottomSheet ? 20 : WsSpacing.xl,
            vertical: bottomSheet ? 14 : 20,
          ),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: WsColors.border)),
          ),
          child: Row(
            spacing: WsSpacing.md,
            children: [
              Expanded(
                child: Text(
                  'Filtros Avançados',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.headlineMd.copyWith(
                    color: WsColors.textPrimary,
                  ),
                ),
              ),
              Semantics(
                identifier: 'ordersList.sideSheet.close',
                button: true,
                child: IconButton(
                  onPressed: onClose,
                  tooltip: 'Fechar',
                  visualDensity: WsTouchTarget.isMobile(context)
                      ? VisualDensity.standard
                      : VisualDensity.compact,
                  icon: const Icon(Symbols.close),
                  color: WsColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: bottomSheet ? 20 : WsSpacing.xl,
            vertical: bottomSheet ? 12 : 14,
          ),
          decoration: const BoxDecoration(
            color: WsColors.surfaceContainerLow,
            border: Border(bottom: BorderSide(color: WsColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Filtros (${state.filtersApplied})',
                  style: WsTextStyles.bodySm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: WsColors.textPrimary,
                  ),
                ),
              ),
              Semantics(
                identifier: 'ordersList.filter.clear',
                button: true,
                child: TextButton.icon(
                  onPressed: onClearFilters,
                  icon: const Icon(Symbols.close, size: 16),
                  label: const Text('Limpar'),
                  style: TextButton.styleFrom(
                    foregroundColor: WsColors.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    iconSize: 16,
                    textStyle: WsTextStyles.bodySm.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ).touchSafe(context),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: KeyboardRevealScrollView(
            padding: EdgeInsets.all(bottomSheet ? 20 : WsSpacing.xl),
            child: OrdersListFiltersBody(
              state: state,
              availableTypes: availableTypes,
              availableBrands: availableBrands,
              onOnlyOpenChanged: onOnlyOpenChanged,
              onOnlyUrgencyChanged: onOnlyUrgencyChanged,
              onOnlyRevisionChanged: onOnlyRevisionChanged,
              onStatusToggled: onStatusToggled,
              onTypeToggled: onTypeToggled,
              onBrandToggled: onBrandToggled,
              onDateRangeChanged: onDateRangeChanged,
              compact: bottomSheet,
            ),
          ),
        ),
      ],
    );
  }
}

/// Corpo do formulário de filtros (toggles, status, data, tipo e marca).
class OrdersListFiltersBody extends StatelessWidget {
  final OrdersListFilterState state;
  final List<String> availableTypes;
  final List<String> availableBrands;
  final ValueChanged<bool> onOnlyOpenChanged;
  final ValueChanged<bool> onOnlyUrgencyChanged;
  final ValueChanged<bool> onOnlyRevisionChanged;
  final ValueChanged<StatusEnum> onStatusToggled;
  final ValueChanged<String> onTypeToggled;
  final ValueChanged<String> onBrandToggled;
  final void Function(DateTime? start, DateTime? end) onDateRangeChanged;
  final bool compact;

  const OrdersListFiltersBody({
    super.key,
    required this.state,
    required this.availableTypes,
    required this.availableBrands,
    required this.onOnlyOpenChanged,
    required this.onOnlyUrgencyChanged,
    required this.onOnlyRevisionChanged,
    required this.onStatusToggled,
    required this.onTypeToggled,
    required this.onBrandToggled,
    required this.onDateRangeChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final rangeDate = [
      state.initialEntryDate,
      state.finalEntryDate,
    ].nonNulls.map((e) => BrFormat.date(e)).join(' - ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          spacing: compact ? 6 : 14,
          children: [
            _SwitchOptionRow(
              semanticsIdentifier: 'ordersList.panel.onlyOpen',
              label: 'Apenas OS abertas',
              value: state.isOpenPresetActive,
              onChanged: onOnlyOpenChanged,
            ),
            _SwitchOptionRow(
              semanticsIdentifier: 'ordersList.panel.urgency',
              label: 'Apenas urgentes',
              value: state.onlyUrgency,
              onChanged: onOnlyUrgencyChanged,
            ),
            _SwitchOptionRow(
              semanticsIdentifier: 'ordersList.panel.revision',
              label: 'Apenas revisões',
              value: state.onlyRevision,
              onChanged: onOnlyRevisionChanged,
            ),
          ],
        ),
        SizedBox(height: compact ? 20 : WsSpacing.xl),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              'Status da OS',
              style: WsTextStyles.bodySm.copyWith(
                fontWeight: FontWeight.w600,
                color: WsColors.textPrimary,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: WsTouchTarget.isMobile(context) ? 0 : 8,
              children: [
                for (final status in StatusEnum.selectableValues)
                  _SemanticStatusChip(
                    status: status,
                    selected: state.selectedStatuses.contains(status),
                    onTap: () => onStatusToggled(status),
                  ),
              ],
            ),
          ],
        ),
        SizedBox(height: compact ? 20 : WsSpacing.xl),
        CustomDateFormField(
          headerLabel: 'Data de entrada',
          semanticsIdentifier: 'ordersList.panel.entryDate',
          hintText: 'Período de entrada',
          value: rangeDate,
          datePickerType: DatePickerType.range,
          onSelected: onDateRangeChanged,
          onClear: () => onDateRangeChanged(null, null),
        ),
        SizedBox(height: compact ? 20 : WsSpacing.xl),
        SearchableDropdownFormField<String>(
          semanticsIdentifier: 'ordersList.panel.type',
          clearOnAccept: true,
          headerLabelText: 'Tipo de aparelho',
          hintText: 'Busque pelo tipo',
          searchFn: (query) async {
            if (query.isEmpty) return availableTypes;
            return availableTypes
                .where((e) => e.toLowerCase().contains(query.toLowerCase()))
                .toList();
          },
          getName: (item) => item,
          getId: (item) => availableTypes.indexOf(item),
          onAccept: onTypeToggled,
        ),
        SizedBox(height: compact ? 20 : WsSpacing.xl),
        SearchableDropdownFormField<String>(
          semanticsIdentifier: 'ordersList.panel.brand',
          clearOnAccept: true,
          headerLabelText: 'Marca do aparelho',
          hintText: 'Busque pela marca',
          searchFn: (query) async {
            if (query.isEmpty) return availableBrands;
            return availableBrands
                .where((e) => e.toLowerCase().contains(query.toLowerCase()))
                .toList();
          },
          getName: (item) => item,
          getId: (item) => availableBrands.indexOf(item),
          onAccept: onBrandToggled,
        ),
      ],
    );
  }
}

class _SemanticStatusChip extends StatelessWidget {
  final StatusEnum status;
  final bool selected;
  final VoidCallback onTap;

  const _SemanticStatusChip({
    required this.status,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dotColor = WsStatusBadge.colorsFor(status).foreground;

    return Semantics(
      identifier: 'ordersList.panel.statusChip.${status.dbName}',
      button: true,
      selected: selected,
      child: WsTouchTarget(
        child: Material(
          color: selected ? WsColors.primaryTint : WsColors.surface,
          shape: StadiumBorder(
            side: BorderSide(
              color: selected ? WsColors.primaryBorder : WsColors.border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            mouseCursor: SystemMouseCursors.click,
            onTap: onTap,
            hoverColor: WsColors.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      status.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WsTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w500,
                        color: selected
                            ? WsColors.primary
                            : WsColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchOptionRow extends StatelessWidget {
  final String semanticsIdentifier;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchOptionRow({
    required this.semanticsIdentifier,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: Text(
            label,
            style: WsTextStyles.bodyMd.copyWith(
              fontWeight: FontWeight.w500,
              color: WsColors.textPrimary,
            ),
          ),
        ),
        SwitchFormField(
          semanticsIdentifier: semanticsIdentifier,
          initialValue: value,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
