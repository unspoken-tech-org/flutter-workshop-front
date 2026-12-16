import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/models/customer_device/device_customer.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/widgets/dialogs/add_payment_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/service_order/payment_visuals.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Card lateral de Pagamentos (D-9): indicadores Total / Pago / Falta e
/// linha do tempo dos pagamentos, do mais recente ao mais antigo.
class OrderPaymentsCard extends StatelessWidget {
  final DeviceCustomer deviceCustomer;
  final ValueChanged<AddPaymentResult> onAddPayment;

  /// No layout mobile (< 800px) o card vira acordeão recolhido por padrão.
  final bool collapsible;
  final bool initiallyExpanded;

  const OrderPaymentsCard({
    super.key,
    required this.deviceCustomer,
    required this.onAddPayment,
    this.collapsible = false,
    this.initiallyExpanded = false,
  });

  Future<void> _openAddPaymentDialog(BuildContext context) async {
    final result = await AddPaymentDialog.show(
      context,
      deviceCustomer: deviceCustomer,
    );
    if (result == null) return;
    onAddPayment(result);
  }

  @override
  Widget build(BuildContext context) {
    final isDisposed = deviceCustomer.deviceStatus == StatusEnum.disposed;
    final isRevision = deviceCustomer.revision;
    final onAdd = (isDisposed || isRevision)
        ? null
        : () => _openAddPaymentDialog(context);
    final disabledTooltip = isRevision
        ? 'Revisão é sem cobrança. Desmarque a revisão para cobrar'
        : isDisposed
        ? 'Pagamentos não são permitidos para aparelho descartado'
        : null;
    if (collapsible) {
      return _CollapsiblePaymentsCard(
        deviceCustomer: deviceCustomer,
        onAdd: onAdd,
        disabledTooltip: disabledTooltip,
        initiallyExpanded: initiallyExpanded,
      );
    }
    return WsCard(
      child: _PaymentsCardContent(
        summary: _PaymentSummary.of(deviceCustomer),
        onAdd: onAdd,
        disabledTooltip: disabledTooltip,
      ),
    );
  }
}

/// Corpo compartilhado do card de Pagamentos (desktop fixo e mobile em
/// acordeão).
class _PaymentsCardContent extends StatelessWidget {
  final _PaymentSummary summary;
  final VoidCallback? onAdd;
  final String? disabledTooltip;
  final bool showHeader;
  final bool showAddButton;
  final double spacing;

  const _PaymentsCardContent({
    required this.summary,
    required this.onAdd,
    required this.disabledTooltip,
    this.showHeader = true,
    this.showAddButton = false,
    this.spacing = 16,
  });

  @override
  Widget build(BuildContext context) {
    final state = summary.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: [
        if (showHeader)
          _CardHeader(onAdd: onAdd, disabledTooltip: disabledTooltip)
        else if (showAddButton)
          Align(
            alignment: Alignment.centerRight,
            child: _AddButton(onAdd: onAdd, disabledTooltip: disabledTooltip),
          ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: _StatTile(label: 'Total', value: summary.total),
            ),
            Expanded(
              child: _StatTile(
                label: 'Pago',
                value: summary.paid,
                color: WsColors.success,
              ),
            ),
            Expanded(
              child: _StatTile(
                label: 'Falta',
                value: summary.remaining,
                color: state == _PaymentState.pending
                    ? WsColors.warning
                    : WsColors.textPrimary,
                highlighted: state == _PaymentState.pending,
              ),
            ),
          ],
        ),
        const _SectionLabel('Histórico'),
        if (summary.payments.isEmpty)
          const _EmptyPayments()
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < summary.payments.length; i++)
                _TimelineEntry(
                  payment: summary.payments[i],
                  isLast: i == summary.payments.length - 1,
                ),
            ],
          ),
      ],
    );
  }
}

/// Acordeão de Pagamentos do layout mobile: recolhido mostra o resumo
/// `Total · Pago · Falta`; aberto preserva "Adicionar", indicadores e
/// histórico de pagamentos.
class _CollapsiblePaymentsCard extends StatefulWidget {
  final DeviceCustomer deviceCustomer;
  final VoidCallback? onAdd;
  final String? disabledTooltip;
  final bool initiallyExpanded;

  const _CollapsiblePaymentsCard({
    required this.deviceCustomer,
    required this.onAdd,
    required this.disabledTooltip,
    required this.initiallyExpanded,
  });

  @override
  State<_CollapsiblePaymentsCard> createState() =>
      _CollapsiblePaymentsCardState();
}

class _CollapsiblePaymentsCardState extends State<_CollapsiblePaymentsCard> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final summary = _PaymentSummary.of(widget.deviceCustomer);
    final summaryStyle = WsTextStyles.labelMd.copyWith(
      fontFamily: WsFonts.mono,
      fontWeight: FontWeight.w500,
      color: WsColors.textMuted,
    );
    final paidColor = summary.paid.cents > 0
        ? WsColors.success
        : WsColors.textMuted;
    final remainingColor = summary.state == _PaymentState.pending
        ? WsColors.warning
        : WsColors.textMuted;
    return WsCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            identifier: 'orderDetails.payments.toggle',
            button: true,
            expanded: _expanded,
            child: InkWell(
              mouseCursor: SystemMouseCursors.click,
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Symbols.account_balance_wallet,
                        size: 18,
                        color: WsColors.primary,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            'Pagamentos',
                            style: WsTextStyles.titleSm.copyWith(
                              color: WsColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Total: ${summary.total.toBrCurrency}',
                            style: summaryStyle,
                          ),
                          Text(
                            'Pago: ${summary.paid.toBrCurrency}',
                            style: summaryStyle.copyWith(color: paidColor),
                          ),
                          Text(
                            'Falta: ${summary.remaining.toBrCurrency}',
                            style: summaryStyle.copyWith(color: remainingColor),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        _expanded ? Symbols.expand_less : Symbols.expand_more,
                        size: 20,
                        color: WsColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1, thickness: 1, color: WsColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: _PaymentsCardContent(
                summary: summary,
                onAdd: widget.onAdd,
                disabledTooltip: widget.disabledTooltip,
                showHeader: false,
                showAddButton: true,
                spacing: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Modelo de resumo e helpers compartilhados
// ---------------------------------------------------------------------------

enum _PaymentState { noValue, pending, settled }

class _PaymentSummary {
  final Money total;
  final Money paid;
  final List<CustomerDevicePayment> payments;

  const _PaymentSummary({
    required this.total,
    required this.paid,
    required this.payments,
  });

  factory _PaymentSummary.of(DeviceCustomer dc) {
    final payments = [...dc.payments]
      ..sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
    final total = dc.revision ? Money.zero : (dc.serviceValue ?? Money.zero);
    return _PaymentSummary(
      total: total,
      paid: payments.fold(Money.zero, (sum, p) => sum + p.paymentValue),
      payments: payments,
    );
  }

  Money get remaining {
    final diff = total - paid;
    return diff.isNegative ? Money.zero : diff;
  }

  _PaymentState get state {
    if (total.isZero && payments.isEmpty) return _PaymentState.noValue;
    return remaining.isPositive ? _PaymentState.pending : _PaymentState.settled;
  }
}

class _CardHeader extends StatelessWidget {
  final VoidCallback? onAdd;
  final String? disabledTooltip;

  const _CardHeader({required this.onAdd, this.disabledTooltip});

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 8,
      children: [
        const Icon(
          Symbols.account_balance_wallet,
          size: 20,
          color: WsColors.primary,
        ),
        const Expanded(
          child: Text(
            'Pagamentos',
            overflow: TextOverflow.ellipsis,
            style: WsTextStyles.headlineMd,
          ),
        ),
        _AddButton(onAdd: onAdd, disabledTooltip: disabledTooltip),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback? onAdd;
  final String? disabledTooltip;

  const _AddButton({required this.onAdd, this.disabledTooltip});

  @override
  Widget build(BuildContext context) {
    final enabled = onAdd != null;
    return Tooltip(
      message: enabled
          ? 'Registrar pagamento'
          : (disabledTooltip ?? 'Pagamentos bloqueados'),
      child: Semantics(
        identifier: 'orderDetails.addPayment',
        child: FilledButton.icon(
          onPressed: onAdd,
          style: FilledButton.styleFrom(
            backgroundColor: WsColors.primary,
            foregroundColor: WsColors.onPrimary,
            disabledBackgroundColor: WsColors.surfaceSubtle,
            disabledForegroundColor: WsColors.textMuted,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            side: enabled ? null : const BorderSide(color: WsColors.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(WsRadius.sm),
            ),
            textStyle: WsTextStyles.bodySm.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          icon: const Icon(Symbols.add, size: 16),
          label: const Text('Adicionar'),
        ),
      ),
    );
  }
}

class _EmptyPayments extends StatelessWidget {
  const _EmptyPayments();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: WsColors.surfaceHover,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.borderStrong),
      ),
      child: Text(
        'Nenhum pagamento registrado',
        textAlign: TextAlign.center,
        style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: WsTextStyles.labelMd.copyWith(
        letterSpacing: 0.6,
        color: WsColors.textMuted,
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final Money value;
  final Color color;
  final bool highlighted;

  const _StatTile({
    required this.label,
    required this.value,
    this.color = WsColors.textPrimary,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: highlighted ? WsColors.warningTint : WsColors.surface,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(
          color: highlighted ? WsColors.warningBorder : WsColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            label,
            style: WsTextStyles.labelMd.copyWith(color: WsColors.textMuted),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value.toBrCurrency,
              style: WsTextStyles.bodySm.copyWith(
                fontFamily: WsFonts.mono,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  final CustomerDevicePayment payment;
  final bool isLast;

  const _TimelineEntry({required this.payment, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final isBudgetFee = payment.category == PaymentCategory.budgetFee;
    final iconColor = isBudgetFee ? WsColors.success : WsColors.primary;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: WsColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(WsRadius.sm),
                    border: Border.all(color: WsColors.border),
                  ),
                  child: Icon(
                    payment.paymentType.icon,
                    size: 15,
                    color: iconColor,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      color: WsColors.border,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: WsColors.surfaceHover,
                  borderRadius: BorderRadius.circular(WsRadius.md),
                  border: Border.all(color: WsColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          payment.paymentValue.toBrCurrency,
                          style: WsTextStyles.bodySm.copyWith(
                            fontFamily: WsFonts.mono,
                            fontWeight: FontWeight.w600,
                            color: WsColors.textPrimary,
                          ),
                        ),
                        Text(
                          ' · ',
                          style: WsTextStyles.bodySm.copyWith(
                            fontFamily: WsFonts.mono,
                            color: WsColors.textSecondary,
                          ),
                        ),
                        Text(
                          payment.category.shortLabel,
                          style: WsTextStyles.bodySm.copyWith(
                            fontFamily: WsFonts.mono,
                            fontWeight: FontWeight.w600,
                            color: WsColors.textPrimary,
                          ),
                        ),
                        Text(
                          ' · ',
                          style: WsTextStyles.bodySm.copyWith(
                            fontFamily: WsFonts.mono,
                            color: WsColors.textSecondary,
                          ),
                        ),
                        Text(
                          payment.paymentType.displayName,
                          style: WsTextStyles.bodySm.copyWith(
                            fontFamily: WsFonts.mono,
                            fontWeight: FontWeight.w600,
                            color: WsColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        Text(
                          payment.paymentDate.formatDateTime(),
                          style: WsTextStyles.labelMd.copyWith(
                            fontWeight: FontWeight.w400,
                            fontFamily: WsFonts.mono,
                            color: WsColors.textMuted,
                          ),
                        ),
                        if (payment.receivedBy?.isNotEmpty == true)
                          Text(
                            'Recebido por ${payment.receivedBy}',
                            style: WsTextStyles.labelMd.copyWith(
                              fontWeight: FontWeight.w400,
                              color: WsColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
