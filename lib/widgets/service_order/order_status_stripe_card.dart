import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/extensions/string_extensions.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/models/service_order/service_order_summary.dart';
import 'package:flutter_workshop_front/widgets/customer_device/revision_chip.dart';
import 'package:flutter_workshop_front/widgets/customer_device/urgency_chip.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';
import 'package:flutter_workshop_front/widgets/hoverable_card.dart';
import 'package:flutter_workshop_front/widgets/service_order/status_selector.dart';

class OrderCardDevice {
  final String code;
  final String title;
  final String? label;

  const OrderCardDevice({required this.code, required this.title, this.label});
}

/// Faixa de status (D-13): borda esquerda na cor do status; linha 1 com código
/// da OS/aparelho à esquerda e badges/status à direita; linha 2 com aparelho e
/// cliente; bloco suave para o defeito; rodapé com datas e valor.
class OrderStatusStripeCard extends StatelessWidget {
  final String semanticsId;
  final int orderNumber;
  final StatusEnum status;
  final String problem;
  final DateTime entryDate;
  final DateTime? departureDate;
  final Money? value;
  final bool hasUrgency;
  final bool isRevision;
  final OrderCardDevice? device;
  final String? customerName;
  final List<Widget> extraBadges;
  final Widget? trailing;
  final Widget? expandedContent;
  final int problemMaxLines;
  final VoidCallback? onTap;

  const OrderStatusStripeCard({
    super.key,
    required this.semanticsId,
    required this.orderNumber,
    required this.status,
    required this.problem,
    required this.entryDate,
    this.departureDate,
    this.value,
    this.hasUrgency = false,
    this.isRevision = false,
    this.device,
    this.customerName,
    this.extraBadges = const [],
    this.trailing,
    this.expandedContent,
    this.problemMaxLines = 2,
    this.onTap,
  });

  factory OrderStatusStripeCard.fromSummary({
    Key? key,
    required ServiceOrderSummary order,
    required String semanticsId,
    required VoidCallback? onTap,
  }) {
    final badges = <Widget>[];
    if (order.warrantyUntil != null) {
      badges.add(
        WsWarrantyBadge(
          label: order.inWarranty
              ? 'Garantia até ${order.warrantyUntil!.formatDate()}'
              : 'Garantia vencida em ${order.warrantyUntil!.formatDate()}',
          expired: !order.inWarranty,
        ),
      );
    }
    return OrderStatusStripeCard(
      key: key,
      semanticsId: semanticsId,
      orderNumber: order.id,
      status: order.status,
      problem: order.problem,
      entryDate: order.entryDate,
      departureDate: order.departureDate,
      value: order.totalValue,
      hasUrgency: order.urgency,
      isRevision: order.revision,
      device: OrderCardDevice(
        code: order.customerDeviceCode,
        title: order.displayDeviceName,
        label: order.label,
      ),
      customerName: order.customerName,
      extraBadges: badges,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final (_, stripe, _) = status.colors;
    return Semantics(
      identifier: semanticsId,
      container: true,
      button: onTap != null,
      child: HoverableCard(
        onTap: onTap,
        padding: EdgeInsets.zero,
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: stripe, width: 4)),
          ),
          padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        Text(
                          'OS-${orderNumber.toString().padLeft(4, '0')}',
                          style: WsTextStyles.cardTitle,
                        ),
                        if (device != null)
                          WsDeviceCodeBadge(code: device!.code),
                      ],
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (hasUrgency) const UrgencyChip(hasUrgency: true),
                        if (isRevision) const RevisionChip(revision: true),
                        ...extraBadges,
                        StatusPill(status: status),
                      ],
                    ),
                  ],
                ),
              ),
              if (device != null || customerName != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    if (device != null) _DeviceLine(device: device!),
                    if (customerName != null)
                      _CustomerLine(name: customerName!),
                  ],
                ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: WsColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 7,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1.5),
                      child: Icon(
                        Icons.report_problem_outlined,
                        size: 15,
                        color: WsColors.textMuted,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        problem,
                        maxLines: problemMaxLines,
                        overflow: TextOverflow.ellipsis,
                        style: WsTextStyles.bodySmall.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: _DatesLine(
                      entryDate: entryDate,
                      departureDate: departureDate,
                    ),
                  ),
                  if (value != null && value!.isPositive)
                    Text(
                      value!.toBrCurrency,
                      style: WsTextStyles.cardTitle.copyWith(
                        color: WsColors.secondaryDark,
                      ),
                    ),
                  ?trailing,
                ],
              ),
              ?expandedContent,
            ],
          ),
        ),
      ),
    );
  }
}

class OrderCardBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  const OrderCardBadge({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(icon, size: 12, color: foreground),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: WsTextStyles.badge.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceLine extends StatelessWidget {
  final OrderCardDevice device;

  const _DeviceLine({required this.device});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        Text(
          device.title.capitalizeAllWords,
          style: WsTextStyles.bodySmall.copyWith(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: WsColors.textPrimary,
          ),
        ),
        if (device.label != null && device.label!.trim().isNotEmpty)
          _LabelLine(label: device.label!),
      ],
    );
  }
}

class _LabelLine extends StatelessWidget {
  final String label;

  const _LabelLine({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(Icons.label_outline, size: 16, color: Colors.amber.shade800),
        Flexible(
          child: Text(
            'Identificação: ${label.capitalizeFirst}',
            style: WsTextStyles.fieldLabel.copyWith(
              color: WsColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _CustomerLine extends StatelessWidget {
  final String name;

  const _CustomerLine({required this.name});

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 5,
      children: [
        const Icon(
          Icons.person_outline_rounded,
          size: 16,
          color: WsColors.textMuted,
        ),
        Expanded(
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            style: WsTextStyles.bodySmall.copyWith(
              color: WsColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _DatesLine extends StatelessWidget {
  final DateTime entryDate;
  final DateTime? departureDate;

  const _DatesLine({required this.entryDate, this.departureDate});

  @override
  Widget build(BuildContext context) {
    final departure = departureDate;
    final labelStyle = WsTextStyles.caption.copyWith(
      color: WsColors.textSecondary,
      fontWeight: FontWeight.w500,
      height: 1.25,
    );
    final valueStyle = WsTextStyles.caption.copyWith(
      color: WsColors.textPrimary,
      fontWeight: FontWeight.w600,
      height: 1.25,
    );
    return Text.rich(
      TextSpan(
        style: labelStyle,
        children: [
          const WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: EdgeInsets.only(right: 6),
              child: Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: WsColors.textMuted,
              ),
            ),
          ),
          const TextSpan(text: 'Entrada '),
          TextSpan(text: entryDate.formatDateTime(), style: valueStyle),
          if (departure != null) ...[
            TextSpan(
              text: '  ·  ',
              style: labelStyle.copyWith(color: WsColors.textMuted),
            ),
            const TextSpan(text: 'Saída '),
            TextSpan(text: departure.formatDateTime(), style: valueStyle),
          ],
        ],
      ),
    );
  }
}

class OrderStatusCompactCard extends StatelessWidget {
  final String semanticsId;
  final int orderNumber;
  final StatusEnum status;
  final String problem;
  final DateTime entryDate;
  final DateTime? departureDate;
  final Money? value;
  final bool hasUrgency;
  final bool isRevision;
  final VoidCallback? onTap;

  const OrderStatusCompactCard({
    super.key,
    required this.semanticsId,
    required this.orderNumber,
    required this.status,
    required this.problem,
    required this.entryDate,
    this.departureDate,
    this.value,
    this.hasUrgency = false,
    this.isRevision = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (_, stripe, _) = status.colors;
    return Semantics(
      identifier: semanticsId,
      button: onTap != null,
      container: true,
      child: HoverableCard(
        onTap: onTap,
        elevationOnHover: onTap == null ? 0 : 3,
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: stripe, width: 4)),
          ),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      'OS-${orderNumber.toString().padLeft(4, '0')}',
                      style: WsTextStyles.cardTitle.copyWith(fontSize: 15.5),
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (hasUrgency) const UrgencyChip(hasUrgency: true),
                        if (isRevision) const RevisionChip(revision: true),
                        StatusPill(status: status, dense: true),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: WsColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 7,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1.5),
                      child: Icon(
                        Icons.report_problem_outlined,
                        size: 15,
                        color: WsColors.textMuted,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        problem,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: WsTextStyles.bodySmall.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: _DatesLine(
                      entryDate: entryDate,
                      departureDate: departureDate,
                    ),
                  ),
                  if (value != null && value!.isPositive)
                    Text(
                      value!.toBrCurrency,
                      style: WsTextStyles.fieldLabel.copyWith(
                        color: WsColors.secondaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (onTap != null)
                    const Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: WsColors.textSecondary,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
