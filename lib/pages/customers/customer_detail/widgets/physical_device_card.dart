import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_summary.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:flutter_workshop_front/widgets/service_order/ws_order_card.dart';
import 'package:material_symbols_icons/symbols.dart';

class PhysicalDeviceCard extends StatelessWidget {
  final CustomerDeviceSummary device;
  final bool isExpanded;
  final bool isLoadingOrders;
  final List<CustomerDeviceOrderSummary>? expandedOrders;
  final AppFailure? ordersError;
  final VoidCallback? onRetryOrders;
  final VoidCallback onToggleExpand;
  final VoidCallback onAddSimilar;

  /// Layout compacto do celular (Stitch "Detalhe do Cliente — Mobile").
  final bool compact;

  const PhysicalDeviceCard({
    super.key,
    required this.device,
    required this.isExpanded,
    this.isLoadingOrders = false,
    this.expandedOrders,
    this.ordersError,
    this.onRetryOrders,
    required this.onToggleExpand,
    required this.onAddSimilar,
    this.compact = false,
  });

  static bool _hasMetadata(CustomerDeviceSummary device) {
    final hasLabel = device.label != null && device.label!.trim().isNotEmpty;
    final hasSerial =
        device.serialNumber != null && device.serialNumber!.trim().isNotEmpty;
    final hasNotes =
        device.physicalNotes != null && device.physicalNotes!.trim().isNotEmpty;
    return hasLabel || hasSerial || hasNotes;
  }

  List<CustomerDeviceOrderSummary> _resolvedOrders(
    CustomerDeviceOrderSummary? latestOrder,
  ) {
    final orders = expandedOrders;
    if (orders != null && orders.isNotEmpty) return orders;
    if (latestOrder != null) return [latestOrder];
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final latestOrder = device.lastOrder;
    final withinWarranty = device.inWarranty == true;
    final orders = _resolvedOrders(latestOrder);
    final titleCount = isLoadingOrders
        ? device.orderCount
        : (ordersError != null ? device.orderCount : orders.length);

    if (compact) {
      return _buildCompact(
        context,
        latestOrder: latestOrder,
        withinWarranty: withinWarranty,
        orders: orders,
        titleCount: titleCount,
      );
    }

    return WsCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.lg,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PhysicalDeviceCardHeader(
                device: device,
                withinWarranty: withinWarranty,
              ),
              if (_hasMetadata(device)) ...[
                const SizedBox(height: 10),
                _PhysicalDeviceMetadata(device: device),
              ],
            ],
          ),
          if (latestOrder != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                Text(
                  'Última OS',
                  style: WsTextStyles.labelMd.copyWith(
                    color: WsColors.textMuted,
                    letterSpacing: 0.8,
                  ),
                ),
                WsOrderCard(
                  semanticsId:
                      'customerDetail.device.${device.id}.lastOrder.${latestOrder.id}',
                  orderNumber: latestOrder.id,
                  status: latestOrder.status,
                  problem: latestOrder.problem,
                  entryDate: latestOrder.entryDate,
                  departureDate: latestOrder.departureDate,
                  hasUrgency: latestOrder.urgency,
                  isRevision: latestOrder.revision,
                  showCustomer: false,
                  showDevice: false,
                  showChevron: true,
                  trailingValue:
                      latestOrder.serviceValue + latestOrder.budgetFee,
                  onTap: () => unawaited(
                    WsNavigator.pushServiceOrderDetails(
                      context,
                      latestOrder.id,
                    ),
                  ),
                ),
              ],
            ),
          _PhysicalDeviceActionsRow(
            device: device,
            ordersCount: device.orderCount,
            isExpanded: isExpanded,
            onAddSimilar: onAddSimilar,
            onToggleExpand: onToggleExpand,
          ),
          if (isExpanded)
            _ExpandedOrdersPanel(
              deviceCode: device.code,
              titleCount: titleCount,
              isLoading: isLoadingOrders,
              error: ordersError,
              orders: orders,
              onRetry: onRetryOrders,
            ),
        ],
      ),
    );
  }

  Widget _buildCompact(
    BuildContext context, {
    required CustomerDeviceOrderSummary? latestOrder,
    required bool withinWarranty,
    required List<CustomerDeviceOrderSummary> orders,
    required int titleCount,
  }) {
    final colorsText = device.colors.map((c) => c.name).join('/');
    final title = colorsText.isEmpty
        ? device.displayName
        : '${device.displayName} ($colorsText)';
    final openOrderId = device.openOrderId;
    final warrantyUntil = device.warrantyUntil;

    final badges = <Widget>[
      if (device.disposed)
        Semantics(
          identifier: 'customerDetail.device.${device.code}.disposedBadge',
          container: true,
          child: const WsStatusBadge(
            status: StatusEnum.disposed,
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          ),
        ),
      if (device.hasOpenOrder)
        Semantics(
          identifier: 'customerDetail.device.${device.code}.openOrderBadge',
          container: true,
          child: _OpenOrderPill(openOrderId: openOrderId),
        ),
      if (warrantyUntil != null)
        _DeviceWarrantyPill(
          label: withinWarranty
              ? 'Garantia até ${warrantyUntil.formatDate()}'
              : 'Garantia vencida em ${warrantyUntil.formatDate()}',
          active: withinWarranty,
        ),
    ];

    return WsCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      device.code,
                      style: WsTextStyles.labelMd.copyWith(
                        fontFamily: WsFonts.mono,
                        fontWeight: FontWeight.w600,
                        color: WsColors.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      title,
                      style: WsTextStyles.titleSm.copyWith(
                        color: WsColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                if (badges.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: badges,
                  ),
                if (_hasMetadata(device))
                  _PhysicalDeviceMetadata(device: device, compact: true),
                if (latestOrder != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      Text(
                        'Última OS',
                        style: WsTextStyles.labelMd.copyWith(
                          color: WsColors.textMuted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      WsOrderCard(
                        semanticsId:
                            'customerDetail.device.${device.id}.lastOrder.${latestOrder.id}',
                        orderNumber: latestOrder.id,
                        status: latestOrder.status,
                        problem: latestOrder.problem,
                        entryDate: latestOrder.entryDate,
                        departureDate: latestOrder.departureDate,
                        hasUrgency: latestOrder.urgency,
                        isRevision: latestOrder.revision,
                        showCustomer: false,
                        showDevice: false,
                        showChevron: true,
                        trailingValue:
                            latestOrder.serviceValue + latestOrder.budgetFee,
                        onTap: () => unawaited(
                          WsNavigator.pushServiceOrderDetails(
                            context,
                            latestOrder.id,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (isExpanded)
            _ExpandedOrdersPanel(
              deviceCode: device.code,
              titleCount: titleCount,
              isLoading: isLoadingOrders,
              error: ordersError,
              orders: orders,
              onRetry: onRetryOrders,
              compact: true,
            ),
          _CompactDeviceActionsRow(
            device: device,
            ordersCount: device.orderCount,
            isExpanded: isExpanded,
            onAddSimilar: onAddSimilar,
            onToggleExpand: onToggleExpand,
          ),
        ],
      ),
    );
  }
}

class _PhysicalDeviceCardHeader extends StatelessWidget {
  final CustomerDeviceSummary device;
  final bool withinWarranty;

  const _PhysicalDeviceCardHeader({
    required this.device,
    required this.withinWarranty,
  });

  @override
  Widget build(BuildContext context) {
    final colorsText = device.colors.map((c) => c.name).join('/');
    final title = colorsText.isEmpty
        ? device.displayName
        : '${device.displayName} ($colorsText)';
    final openOrderId = device.openOrderId;
    final warrantyUntil = device.warrantyUntil;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.start,
      spacing: WsSpacing.md,
      runSpacing: WsSpacing.sm,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            WsDeviceCodeBadge(code: device.code),
            Text(
              title,
              style: WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
            ),
          ],
        ),
        Wrap(
          spacing: WsSpacing.sm,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (device.disposed)
              Semantics(
                identifier:
                    'customerDetail.device.${device.code}.disposedBadge',
                container: true,
                child: const WsStatusBadge(
                  status: StatusEnum.disposed,
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                ),
              ),
            if (device.hasOpenOrder)
              Semantics(
                identifier:
                    'customerDetail.device.${device.code}.openOrderBadge',
                container: true,
                child: _OpenOrderPill(openOrderId: openOrderId),
              ),
            if (warrantyUntil != null)
              _DeviceWarrantyPill(
                label: withinWarranty
                    ? 'Garantia até ${warrantyUntil.formatDate()}'
                    : 'Garantia vencida em ${warrantyUntil.formatDate()}',
                active: withinWarranty,
              ),
          ],
        ),
      ],
    );
  }
}

class _OpenOrderPill extends StatelessWidget {
  final int? openOrderId;

  const _OpenOrderPill({required this.openOrderId});

  @override
  Widget build(BuildContext context) {
    final id = openOrderId;
    final label = id == null
        ? 'Na oficina'
        : 'Na oficina (OS-${id.toString().padLeft(4, '0')})';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: const ShapeDecoration(
        color: WsColors.warningTint,
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: WsColors.warning,
              shape: BoxShape.circle,
            ),
          ),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.labelMd.copyWith(
                color: WsColors.warning,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceWarrantyPill extends StatelessWidget {
  final String label;
  final bool active;

  const _DeviceWarrantyPill({required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    final foreground = active ? WsColors.success : WsColors.textSecondary;
    final background = active
        ? WsColors.successTint
        : WsColors.surfaceContainerLow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: ShapeDecoration(
        color: background,
        shape: StadiumBorder(
          side: active
              ? BorderSide.none
              : const BorderSide(color: WsColors.border),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (active) Icon(Symbols.verified_user, size: 14, color: foreground),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.labelMd.copyWith(
                color: foreground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhysicalDeviceMetadata extends StatelessWidget {
  static const double _iconSpacing = WsSpacing.sm;

  final CustomerDeviceSummary device;
  final bool compact;

  const _PhysicalDeviceMetadata({required this.device, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final hasLabel = device.label != null && device.label!.trim().isNotEmpty;
    final hasSerial =
        device.serialNumber != null && device.serialNumber!.trim().isNotEmpty;
    final hasNotes =
        device.physicalNotes != null && device.physicalNotes!.trim().isNotEmpty;

    final items = <Widget>[
      if (hasLabel)
        _InlineMeta(
          prefix: 'Identificação: ',
          value: device.label!.trim(),
          valueStyle: WsTextStyles.bodySm.copyWith(
            color: WsColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      if (hasSerial)
        _InlineMeta(
          prefix: 'Nº de série: ',
          value: device.serialNumber!.trim(),
          valueStyle: WsTextStyles.monoSm.copyWith(
            fontFamily: WsFonts.mono,
            color: WsColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      if (hasNotes)
        Text(
          device.physicalNotes!.trim(),
          style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
        ),
    ];

    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: items,
      );
    }

    final children = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      if (i > 0) {
        children.add(
          Text(
            '•',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textMuted),
          ),
        );
      }
      children.add(items[i]);
    }

    return Wrap(
      spacing: _iconSpacing,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: children,
    );
  }
}

class _InlineMeta extends StatelessWidget {
  final String prefix;
  final String value;
  final TextStyle valueStyle;

  const _InlineMeta({
    required this.prefix,
    required this.value,
    required this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
        children: [
          TextSpan(text: prefix),
          TextSpan(text: value, style: valueStyle),
        ],
      ),
    );
  }
}

class _PhysicalDeviceActionsRow extends StatelessWidget {
  final CustomerDeviceSummary device;
  final int ordersCount;
  final bool isExpanded;
  final VoidCallback onAddSimilar;
  final VoidCallback onToggleExpand;

  const _PhysicalDeviceActionsRow({
    required this.device,
    required this.ordersCount,
    required this.isExpanded,
    required this.onAddSimilar,
    required this.onToggleExpand,
  });

  @override
  Widget build(BuildContext context) {
    final deviceCode = device.code;
    final toggleColor = isExpanded ? WsColors.textMuted : WsColors.primary;

    return Wrap(
      spacing: WsSpacing.sm,
      runSpacing: WsSpacing.sm,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          identifier: 'customerDetail.device.$deviceCode.addSimilar',
          button: true,
          child: Tooltip(
            message:
                'Cadastra um novo aparelho físico com o mesmo tipo, marca e modelo',
            child: OutlinedButton.icon(
              onPressed: onAddSimilar,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: WsTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              icon: const Icon(
                Symbols.devices_other,
                size: 16,
                color: WsColors.primary,
              ),
              label: const Text('Clonar Aparelho'),
            ),
          ),
        ),
        if (ordersCount > 0)
          Semantics(
            identifier: 'customerDetail.device.$deviceCode.toggleExpand',
            button: true,
            child: TextButton(
              onPressed: onToggleExpand,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: toggleColor,
                textStyle: WsTextStyles.bodySm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Icon(Symbols.history, size: 16, color: toggleColor),
                  Text(isExpanded ? 'Recolher' : 'Histórico'),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: WsColors.surface,
                      borderRadius: BorderRadius.circular(WsRadius.xs),
                      border: Border.all(color: WsColors.border),
                    ),
                    child: Text(
                      '$ordersCount',
                      style: WsTextStyles.monoSm.copyWith(
                        color: WsColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    isExpanded ? Symbols.expand_less : Symbols.expand_more,
                    size: 16,
                    color: toggleColor,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ExpandedOrdersPanel extends StatelessWidget {
  final String deviceCode;
  final int titleCount;
  final bool isLoading;
  final AppFailure? error;
  final List<CustomerDeviceOrderSummary> orders;
  final VoidCallback? onRetry;
  final bool compact;

  const _ExpandedOrdersPanel({
    required this.deviceCode,
    required this.titleCount,
    required this.isLoading,
    required this.error,
    required this.orders,
    required this.onRetry,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final failure = error;
    return Container(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 12)
          : const EdgeInsets.all(WsSpacing.lg),
      decoration: compact
          ? const BoxDecoration(
              color: WsColors.surfaceContainerLow,
              border: Border(top: BorderSide(color: WsColors.border)),
            )
          : BoxDecoration(
              color: WsColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(WsRadius.md),
              border: Border.all(color: WsColors.border),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: compact ? 10 : WsSpacing.md,
        children: [
          Text(
            'Histórico completo de OS ($titleCount)',
            style: compact
                ? WsTextStyles.labelMd.copyWith(color: WsColors.textSecondary)
                : WsTextStyles.titleSm.copyWith(color: WsColors.textPrimary),
          ),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (failure != null)
            _HistoryFailureBanner(
              deviceCode: deviceCode,
              failure: failure,
              onRetry: onRetry,
            )
          else
            for (final order in orders)
              WsOrderCard(
                semanticsId: 'customerDetail.orderItem.${order.id}',
                orderNumber: order.id,
                status: order.status,
                problem: order.problem,
                entryDate: order.entryDate,
                departureDate: order.departureDate,
                hasUrgency: order.urgency,
                isRevision: order.revision,
                showCustomer: false,
                showDevice: false,
                showChevron: true,
                trailingValue: order.serviceValue + order.budgetFee,
                inWarranty: order.inWarranty == true,
                warrantyLabel: order.inWarranty == true
                    ? (order.warrantyDays != null
                          ? 'Garantia ${order.warrantyDays}d ativa'
                          : 'Garantia ativa')
                    : null,
                onTap: () => unawaited(
                  WsNavigator.pushServiceOrderDetails(context, order.id),
                ),
              ),
        ],
      ),
    );
  }
}

class _CompactDeviceActionsRow extends StatelessWidget {
  final CustomerDeviceSummary device;
  final int ordersCount;
  final bool isExpanded;
  final VoidCallback onAddSimilar;
  final VoidCallback onToggleExpand;

  const _CompactDeviceActionsRow({
    required this.device,
    required this.ordersCount,
    required this.isExpanded,
    required this.onAddSimilar,
    required this.onToggleExpand,
  });

  @override
  Widget build(BuildContext context) {
    final deviceCode = device.code;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: WsColors.surface,
        border: Border(top: BorderSide(color: WsColors.border)),
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Semantics(
              identifier: 'customerDetail.device.$deviceCode.addSimilar',
              button: true,
              child: Tooltip(
                message:
                    'Cadastra um novo aparelho físico com o mesmo tipo, marca e modelo',
                child: _CompactActionButton(
                  icon: Symbols.devices_other,
                  label: 'Clonar Aparelho',
                  onTap: onAddSimilar,
                  expanded: false,
                ),
              ),
            ),
          ),
          if (ordersCount > 0)
            Expanded(
              child: Semantics(
                identifier: 'customerDetail.device.$deviceCode.toggleExpand',
                button: true,
                child: _CompactActionButton(
                  icon: Symbols.history,
                  label: isExpanded ? 'Recolher' : 'Histórico',
                  count: ordersCount,
                  iconAfter: isExpanded
                      ? Symbols.expand_less
                      : Symbols.expand_more,
                  onTap: onToggleExpand,
                  expanded: isExpanded,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CompactActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final int? count;
  final IconData? iconAfter;
  final VoidCallback onTap;
  final bool expanded;

  const _CompactActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.expanded,
    this.count,
    this.iconAfter,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = expanded ? WsColors.primary : WsColors.textPrimary;
    final iconColor = expanded ? WsColors.primary : WsColors.textSecondary;
    final background = expanded ? WsColors.primaryTint : WsColors.surface;
    final borderColor = expanded
        ? WsColors.primary.withValues(alpha: 0.3)
        : WsColors.border;
    return Material(
      color: background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WsRadius.sm),
        side: BorderSide(color: borderColor),
      ),
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: onTap,
        hoverColor: expanded
            ? WsColors.primary.withValues(alpha: 0.08)
            : WsColors.surfaceSubtle,
        splashColor: WsColors.primaryOverlay,
        highlightColor: WsColors.primaryOverlay,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                Icon(icon, size: 18, color: iconColor),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WsTextStyles.bodySm.copyWith(
                      color: foreground,
                      fontWeight: expanded ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (count != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: WsColors.surface,
                      borderRadius: BorderRadius.circular(WsRadius.xs),
                      border: Border.all(
                        color: expanded
                            ? WsColors.primary.withValues(alpha: 0.2)
                            : WsColors.border,
                      ),
                    ),
                    child: Text(
                      '$count',
                      style: WsTextStyles.monoSm.copyWith(
                        fontSize: 11,
                        color: expanded ? WsColors.primary : WsColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                if (iconAfter != null)
                  Icon(iconAfter, size: 18, color: iconColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryFailureBanner extends StatelessWidget {
  final String deviceCode;
  final AppFailure failure;
  final VoidCallback? onRetry;

  const _HistoryFailureBanner({
    required this.deviceCode,
    required this.failure,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final retry = onRetry;
    return Semantics(
      identifier: 'customerDetail.device.$deviceCode.historyError',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(WsSpacing.md),
        decoration: BoxDecoration(
          color: WsColors.dangerTint,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          border: Border.all(color: WsColors.dangerBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.sm,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Symbols.error_outline,
                size: 18,
                color: WsColors.danger,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: WsSpacing.sm,
                children: [
                  Text(
                    failure.messageOr(
                      'Não foi possível carregar o histórico completo de OS do aparelho.',
                    ),
                    style: WsTextStyles.bodySm.copyWith(
                      color: WsColors.danger,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (retry != null)
                    Semantics(
                      identifier:
                          'customerDetail.device.$deviceCode.retryHistory',
                      button: true,
                      child: OutlinedButton.icon(
                        onPressed: retry,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: const Size(0, 30),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: WsTextStyles.labelMd.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        icon: const Icon(Symbols.refresh, size: 14),
                        label: const Text('Tentar novamente'),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
