import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/customer_device/device_customer.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/devices/device_details/widgets/customer_device_payment_item.dart';
import 'package:flutter_workshop_front/pages/devices/device_details/widgets/empty_payments_widget.dart';
import 'package:flutter_workshop_front/pages/devices/device_details/widgets/payment_totals_widget.dart';
import 'package:flutter_workshop_front/pages/prototypes/onda2/order_details/widgets/dialogs/add_payment_dialog.dart';

/// Card lateral de Pagamentos: reutiliza `CustomerDevicePaymentItem`,
/// `EmptyPaymentsWidget` e `PaymentTotalsWidget`, e abre `AddPaymentDialog`
/// com paridade 1:1 com a `main`.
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
    final textTheme = Theme.of(context).textTheme;
    final payments = deviceCustomer.payments;
    final isDisposed = deviceCustomer.deviceStatus == StatusEnum.disposed;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    const Icon(Icons.credit_card),
                    Text(
                      'Pagamentos',
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                Tooltip(
                  message: isDisposed
                      ? 'Pagamentos não são permitidos para aparelho descartado'
                      : 'Registrar pagamento',
                  child: Semantics(
                    identifier: 'proto.orderDetails.addPayment',
                    child: OutlinedButton.icon(
                      onPressed: isDisposed
                          ? null
                          : () => _openAddPaymentDialog(context),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Adicionar'),
                    ),
                  ),
                ),
              ],
            ),
            if (payments.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: payments.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) =>
                      CustomerDevicePaymentItem(payment: payments[index]),
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: EmptyPaymentsWidget()),
              ),
            PaymentTotalsWidget(
              deviceCustomer: deviceCustomer,
              devicePayments: payments,
            ),
          ],
        ),
      ),
    );
  }
}
