import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/models/customer_device/device_customer.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/dialogs/add_payment_dialog.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';

/// Card lateral de Pagamentos (D-9): indicadores Total / Pago / Falta e
/// linha do tempo dos pagamentos, do mais recente ao mais antigo.
class OrderPaymentsCard extends StatelessWidget {
  final DeviceCustomer deviceCustomer;
  final ValueChanged<AddPaymentResult> onAddPayment;

  const OrderPaymentsCard({
    super.key,
    required this.deviceCustomer,
    required this.onAddPayment,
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
    final summary = _PaymentSummary.of(deviceCustomer);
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
    final state = summary.state;
    final (_, _, stateText) = state.colors;
    return WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          _CardHeader(onAdd: onAdd, disabledTooltip: disabledTooltip),
          if (isRevision)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: WsColors.primaryTint,
                borderRadius: BorderRadius.circular(WsRadius.sm),
                border: Border.all(color: WsColors.primaryBorder),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Icon(Icons.info_outline, size: 16, color: WsColors.primary),
                  Expanded(
                    child: Text(
                      'Revisão é sem cobrança. Desmarque a revisão para cobrar.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: WsColors.primaryDark,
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
                child: _StatTile(label: 'Total', value: summary.total),
              ),
              Expanded(
                child: _StatTile(
                  label: 'Pago',
                  value: summary.paid,
                  color: WsColors.warrantyText,
                ),
              ),
              Expanded(
                child: _StatTile(
                  label: 'Falta',
                  value: summary.remaining,
                  color: state == _PaymentState.pending
                      ? stateText
                      : WsColors.textSecondary,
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

  double get progress {
    if (!total.isPositive) return payments.isEmpty ? 0 : 1;
    return (paid.cents / total.cents).clamp(0, 1).toDouble();
  }
}

const _pendingText = Color(0xFFB45309);
const _pendingBg = Color(0xFFFEF3C7);
const _pendingBorder = Color(0xFFFCD34D);

extension on _PaymentState {
  (Color bg, Color border, Color text) get colors => switch (this) {
    _PaymentState.noValue => (
      WsColors.surfaceSubtle,
      WsColors.border,
      WsColors.textSecondary,
    ),
    _PaymentState.pending => (_pendingBg, _pendingBorder, _pendingText),
    _PaymentState.settled => (
      WsColors.warrantyBg,
      WsColors.warrantyBorder,
      WsColors.warrantyText,
    ),
  };
}

extension on PaymentType {
  IconData get icon => switch (this) {
    PaymentType.pix => Icons.pix,
    PaymentType.credito => Icons.credit_card,
    PaymentType.debito => Icons.credit_card_outlined,
    PaymentType.dinheiro => Icons.payments_outlined,
    PaymentType.outro => Icons.more_horiz,
  };
}

extension on PaymentCategory {
  String get shortLabel => switch (this) {
    PaymentCategory.budgetFee => 'Taxa de orçamento',
    PaymentCategory.service => 'Serviço',
  };

  (Color bg, Color text) get colors => switch (this) {
    PaymentCategory.budgetFee => (_pendingBg, _pendingText),
    PaymentCategory.service => (WsColors.primaryTint, WsColors.primary),
  };
}

class _CardHeader extends StatelessWidget {
  final VoidCallback? onAdd;
  final String? disabledTooltip;

  const _CardHeader({required this.onAdd, this.disabledTooltip});

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        const _IconSquare(
          icon: Icons.account_balance_wallet_outlined,
          bg: WsColors.primaryTint,
          fg: WsColors.primary,
        ),
        const Expanded(
          child: Text(
            'Pagamentos',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: WsColors.textPrimary,
            ),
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
    return Tooltip(
      message: onAdd == null
          ? (disabledTooltip ?? 'Pagamentos bloqueados')
          : 'Registrar pagamento',
      child: Semantics(
        identifier: 'proto.orderDetails.addPayment',
        child: OutlinedButton.icon(
          onPressed: onAdd,
          style: OutlinedButton.styleFrom(
            shape: const StadiumBorder(),
            side: BorderSide(
              color: onAdd == null ? WsColors.border : WsColors.primaryBorder,
            ),
            visualDensity: VisualDensity.compact,
          ),
          icon: const Icon(Icons.add, size: 16),
          label: const Text('Adicionar'),
        ),
      ),
    );
  }
}

class _IconSquare extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;
  static const double size = 32;

  const _IconSquare({required this.icon, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(WsRadius.sm),
      ),
      child: Icon(icon, size: size * 0.56, color: fg),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final IconData? icon;

  const _Pill({
    required this.text,
    required this.bg,
    required this.fg,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(WsRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (icon != null) Icon(icon, size: 12, color: fg),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Estado vazio compacto, sem ilustração grande.
class _EmptyPayments extends StatelessWidget {
  const _EmptyPayments();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: WsColors.border),
      ),
      child: const Column(
        spacing: 6,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            color: WsColors.textMuted,
            size: 28,
          ),
          Text(
            'Nenhum pagamento registrado',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: WsColors.textSecondary),
          ),
        ],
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
      style: const TextStyle(
        fontSize: 11,
        letterSpacing: 0.6,
        fontWeight: FontWeight.w600,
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
        color: highlighted ? _pendingBg : WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(
          color: highlighted ? _pendingBorder : WsColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: WsColors.textSecondary,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value.toBrCurrency,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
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
    final (catBg, catFg) = payment.category.colors;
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
                    color: catBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: WsColors.surface, width: 2),
                  ),
                  child: Icon(payment.paymentType.icon, size: 14, color: catFg),
                ),
                if (!isLast)
                  const Expanded(
                    child: VerticalDivider(
                      width: 2,
                      thickness: 2,
                      color: WsColors.border,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          payment.paymentValue.toBrCurrency,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: WsColors.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        payment.paymentDate.formatDateTime(),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: WsColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _Pill(
                        text: payment.category.shortLabel,
                        bg: catBg,
                        fg: catFg,
                      ),
                      _Pill(
                        text: payment.paymentType.displayName,
                        bg: WsColors.surfaceSubtle,
                        fg: WsColors.textSecondary,
                        icon: payment.paymentType.icon,
                      ),
                    ],
                  ),
                  if (payment.receivedBy?.isNotEmpty == true)
                    Text(
                      'Recebido por ${payment.receivedBy}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: WsColors.textMuted,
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
