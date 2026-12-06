import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_alert.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_date_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/searchable_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/switch_form_field.dart';

class OrdersListFilterState {
  final bool onlyOpen;
  final bool onlyRevision;
  final bool onlyUrgency;
  final Set<StatusEnum> selectedStatuses;
  final Set<String> selectedTypes;
  final Set<String> selectedBrands;
  final DateTime? initialEntryDate;
  final DateTime? finalEntryDate;

  /// Alerta operacional ativo (`alert=READY_AWAITING_PICKUP` ou
  /// `alert=WITHOUT_CONTACT`), aplicado pela Home.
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
    this.alert,
  });

  static final Set<StatusEnum> openStatuses = StatusEnum.openValues.toSet();

  bool get isOpenPresetActive =>
      onlyOpen &&
      selectedStatuses.length == openStatuses.length &&
      selectedStatuses.containsAll(openStatuses);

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
    return count;
  }
}

class SelectedFiltersStrip extends StatelessWidget {
  final OrdersListFilterState state;
  final ValueChanged<String> onRemoveType;
  final ValueChanged<String> onRemoveBrand;
  final ValueChanged<StatusEnum> onRemoveStatus;
  final VoidCallback onRemoveAlert;
  final VoidCallback onClearDates;
  final VoidCallback onClearAll;

  const SelectedFiltersStrip({
    super.key,
    required this.state,
    required this.onRemoveType,
    required this.onRemoveBrand,
    required this.onRemoveStatus,
    required this.onRemoveAlert,
    required this.onClearDates,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final hasDateRange =
        state.initialEntryDate != null || state.finalEntryDate != null;
    final hasAnyChip =
        state.selectedTypes.isNotEmpty ||
        state.selectedBrands.isNotEmpty ||
        state.selectedStatuses.isNotEmpty ||
        state.onlyUrgency ||
        state.onlyRevision ||
        state.alert != null ||
        hasDateRange;

    if (!hasAnyChip) return const SizedBox.shrink();

    final dateText = [
      if (state.initialEntryDate != null)
        BrFormat.date(state.initialEntryDate!),
      if (state.finalEntryDate != null) BrFormat.date(state.finalEntryDate!),
    ].join(' - ');

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (state.alert case final alert?)
          Semantics(
            identifier: 'ordersList.alertFilterChip',
            child: Chip(
              avatar: const Icon(Icons.notifications_active_outlined, size: 16),
              label: Text('Alerta: ${alert.label}'),
              onDeleted: onRemoveAlert,
            ),
          ),
        if (state.isOpenPresetActive)
          const Chip(label: Text('Apenas OS abertas'))
        else
          for (final status in state.selectedStatuses)
            Chip(
              label: Text('Status: ${status.displayName}'),
              onDeleted: () => onRemoveStatus(status),
            ),
        for (final type in state.selectedTypes)
          Chip(label: Text('Tipo: $type'), onDeleted: () => onRemoveType(type)),
        for (final brand in state.selectedBrands)
          Chip(
            label: Text('Marca: $brand'),
            onDeleted: () => onRemoveBrand(brand),
          ),
        if (hasDateRange)
          Chip(label: Text('Entrada: $dateText'), onDeleted: onClearDates),
        Semantics(
          identifier: 'ordersList.strip.clearAll',
          child: TextButton.icon(
            onPressed: onClearAll,
            icon: const Icon(Icons.close, size: 16),
            label: const Text('Limpar'),
          ),
        ),
      ],
    );
  }
}

/// Filter form body used inside Prototype A's right side-sheet.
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
  final VoidCallback onClearFilters;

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
    required this.onClearFilters,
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
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              'Filtros (${state.filtersApplied})',
              style: WsTextStyles.cardTitle.copyWith(
                color: WsColors.textPrimary,
              ),
            ),
            Semantics(
              identifier: 'ordersList.filter.clear',
              child: TextButton.icon(
                onPressed: onClearFilters,
                icon: const Icon(Icons.close, size: 16),
                label: const Text('Limpar'),
              ),
            ),
          ],
        ),
        const Divider(height: 20),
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
        const SizedBox(height: 16),
        Text(
          'Status da OS',
          style: WsTextStyles.fieldLabel.copyWith(color: WsColors.textPrimary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final status in StatusEnum.selectableValues)
              _SemanticStatusChip(
                status: status,
                selected: state.selectedStatuses.contains(status),
                onTap: () => onStatusToggled(status),
              ),
          ],
        ),
        const SizedBox(height: 16),
        CustomDateFormField(
          headerLabel: 'Data de entrada',
          semanticsIdentifier: 'ordersList.panel.entryDate',
          hintText: 'Período de entrada',
          value: rangeDate,
          datePickerType: DatePickerType.range,
          onSelected: onDateRangeChanged,
          onClear: () => onDateRangeChanged(null, null),
        ),
        const SizedBox(height: 14),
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
        const SizedBox(height: 14),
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
    final (bgColor, borderColor, textColor) = status.colors;

    return Semantics(
      identifier: 'ordersList.panel.statusChip.${status.dbName}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? bgColor : WsColors.surface,
            borderRadius: BorderRadius.circular(WsRadius.pill),
            border: Border.all(color: selected ? borderColor : WsColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check, size: 14, color: textColor),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  status.displayName,
                  overflow: TextOverflow.ellipsis,
                  style: WsTextStyles.badge.copyWith(
                    color: selected ? textColor : WsColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ],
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
      children: [
        SwitchFormField(
          semanticsIdentifier: semanticsIdentifier,
          initialValue: value,
          onChanged: onChanged,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: WsTextStyles.fieldLabel.copyWith(
              color: WsColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
