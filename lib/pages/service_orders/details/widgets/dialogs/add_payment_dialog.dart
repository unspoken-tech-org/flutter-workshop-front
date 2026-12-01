import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/money/money.dart';
import 'package:flutter_workshop_front/core/text_input_formatters/currency_input_formatter.dart';
import 'package:flutter_workshop_front/core/validators/form_validators.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';
import 'package:flutter_workshop_front/models/customer_device/device_customer.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_view_data.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_date_form_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/ws_dropdown_form_field.dart';
import 'package:flutter_workshop_front/widgets/service_order/payment_visuals.dart';

class AddPaymentResult {
  final PaymentCategory category;
  final PaymentType paymentType;
  final Money amount;
  final DateTime paymentDate;
  final String receivedBy;

  const AddPaymentResult({
    required this.category,
    required this.paymentType,
    required this.amount,
    required this.paymentDate,
    required this.receivedBy,
  });
}

/// Modal de adicionar pagamento com paridade 1:1 com `AddNewPaymentDialog`
/// da `main`, reestilizado no padrão visual Onda 2 e usando
/// `WsDropdownFormField` (ícone/cor da leitura também no formulário).
class AddPaymentDialog extends StatefulWidget {
  final DeviceCustomer deviceCustomer;

  final List<String> technicians;

  const AddPaymentDialog({
    super.key,
    required this.deviceCustomer,
    this.technicians = const [],
  });

  static Future<AddPaymentResult?> show(
    BuildContext context, {
    required DeviceCustomer deviceCustomer,
  }) {
    final technicians = context.read<OrderDetailsCatalog>().technicians;
    return showDialog<AddPaymentResult>(
      context: context,
      builder: (_) => AddPaymentDialog(
        deviceCustomer: deviceCustomer,
        technicians: technicians,
      ),
    );
  }

  @override
  State<AddPaymentDialog> createState() => _AddPaymentDialogState();
}

class _AddPaymentDialogState extends State<AddPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _dateController = TextEditingController();
  final _valueController = TextEditingController();

  PaymentCategory? _selectedCategory;
  PaymentType? _selectedPaymentType;
  DateTime _paymentDate = DateTime.now();
  String? _receivedBy;

  @override
  void initState() {
    super.initState();
    _dateController.text = BrFormat.date(_paymentDate);
    _valueController.text = Money.zero.toBrCurrency;
  }

  @override
  void dispose() {
    _dateController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _formKey.currentState?.save();
    final parsedAmount = Money.tryParseBr(_valueController.text);
    if (_selectedCategory == null ||
        _selectedPaymentType == null ||
        parsedAmount == null ||
        _receivedBy == null) {
      return;
    }
    Navigator.of(context).pop(
      AddPaymentResult(
        category: _selectedCategory!,
        paymentType: _selectedPaymentType!,
        amount: parsedAmount,
        paymentDate: _paymentDate,
        receivedBy: _receivedBy!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dc = widget.deviceCustomer;
    final width = MediaQuery.sizeOf(context).width;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: WsColors.surface,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width < 520 ? width : 480),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 14,
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: WsColors.primaryTint,
                      foregroundColor: WsColors.primary,
                      child: Icon(Icons.credit_card, size: 22),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(
                            'Adicionar pagamento',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            'OS #${dc.deviceId} · Lançamento financeiro',
                            style: const TextStyle(
                              color: WsColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      identifier: 'orderDetails.paymentDialog.close',
                      child: IconButton(
                        tooltip: 'Fechar',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      WsDropdownFormField<PaymentCategory>(
                        semanticsIdentifier:
                            'orderDetails.paymentDialog.category',
                        headerLabel: 'Categoria',
                        errorMaxLines: 2,
                        value: _selectedCategory,
                        items: [
                          for (final category in PaymentCategory.values)
                            WsDropdownOption<PaymentCategory>(
                              value: category,
                              label: category.shortLabel,
                              icon: Icons.circle,
                              iconColor: category.colors.$2,
                              semanticsKey: category.name,
                            ),
                        ],
                        onChanged: (category) {
                          setState(() => _selectedCategory = category);
                        },
                        validator: (category) {
                          if (category == null) {
                            return 'Selecione uma categoria';
                          }
                          if (dc.deviceStatus == StatusEnum.newDevice &&
                              category == PaymentCategory.service) {
                            return 'Pagamentos de serviços não são permitidos para aparelho com status Novo';
                          }
                          if (dc.deviceStatus == StatusEnum.disposed) {
                            return 'Pagamentos não são permitidos para aparelho descartado';
                          }
                          final budgetFee = dc.budgetFee ?? Money.zero;
                          if (!budgetFee.isPositive &&
                              category == PaymentCategory.budgetFee) {
                            return 'Taxa de orçamento não definida';
                          }
                          return null;
                        },
                      ),
                      WsDropdownFormField<PaymentType>(
                        semanticsIdentifier: 'orderDetails.paymentDialog.type',
                        headerLabel: 'Tipo de Pagamento',
                        value: _selectedPaymentType,
                        items: [
                          for (final type in PaymentType.values)
                            WsDropdownOption<PaymentType>(
                              value: type,
                              label: type.displayName,
                              icon: type.icon,
                              semanticsKey: type.name,
                            ),
                        ],
                        onChanged: (type) {
                          setState(() => _selectedPaymentType = type);
                        },
                        validator: FormValidators.selected<PaymentType>(
                          'Selecione um tipo de pagamento',
                        ),
                      ),
                      CustomTextField(
                        semanticsIdentifier: 'orderDetails.paymentDialog.value',
                        headerLabel: 'Valor',
                        controller: _valueController,
                        errorMaxLines: 2,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [CurrencyInputFormatter()],
                        validator: (value) {
                          final parsed = Money.tryParseBr(value);
                          if (parsed == null) {
                            return value != null && value.trim().isNotEmpty
                                ? 'Valor inválido'
                                : 'Informe o valor do pagamento';
                          }
                          if (parsed <= Money.zero) {
                            return 'Informe o valor do pagamento';
                          }
                          if (_selectedCategory == PaymentCategory.budgetFee) {
                            final budgetFee = dc.budgetFee ?? Money.zero;
                            final totalPaidFee = dc.totalPaidFee;
                            final remaining = budgetFee - totalPaidFee;
                            if (budgetFee.isPositive && parsed > remaining) {
                              return 'As taxas já pagas (${totalPaidFee.toBrCurrency}) excedem o valor da taxa de orçamento';
                            }
                          } else if (_selectedCategory ==
                              PaymentCategory.service) {
                            final serviceValue = dc.serviceValue ?? Money.zero;
                            if (!serviceValue.isPositive) {
                              return 'Valor do serviço não definido';
                            }
                            final totalPaid = dc.totalPaid;
                            if (totalPaid + parsed > serviceValue) {
                              return 'O total pago (${(totalPaid + parsed).toBrCurrency}) excede o valor do serviço (${serviceValue.toBrCurrency})';
                            }
                          }
                          return null;
                        },
                      ),
                      CustomDateFormField(
                        semanticsIdentifier: 'orderDetails.paymentDialog.date',
                        headerLabel: 'Data do Pagamento',
                        dateController: _dateController,
                        errorMaxLines: 2,
                        onSelected: (date, _) => _paymentDate = date,
                        onSave: (value) {
                          final parsed = BrFormat.tryParseDate(value);
                          if (parsed != null) _paymentDate = parsed;
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Selecione a data do pagamento';
                          }
                          final parsedDate = BrFormat.tryParseDate(value);
                          if (parsedDate == null) {
                            return 'Data inválida';
                          }
                          final paymentDay = DateTime(
                            parsedDate.year,
                            parsedDate.month,
                            parsedDate.day,
                          );
                          final entryDay = DateTime(
                            dc.entryDate.year,
                            dc.entryDate.month,
                            dc.entryDate.day,
                          );
                          if (paymentDay.isBefore(entryDay)) {
                            return 'A data do pagamento não pode ser anterior à data de entrada (${BrFormat.date(dc.entryDate)})';
                          }
                          return null;
                        },
                      ),
                      WsDropdownFormField<String>(
                        semanticsIdentifier:
                            'orderDetails.paymentDialog.receivedBy',
                        headerLabel: 'Recebido por',
                        hintText: 'Selecione quem recebeu',
                        value: _receivedBy,
                        items: [
                          for (final technician in widget.technicians.toSet())
                            WsDropdownOption<String>(
                              value: technician,
                              label: technician,
                              semanticsKey: technician,
                            ),
                        ],
                        onChanged: (technician) {
                          setState(() => _receivedBy = technician);
                        },
                        validator: FormValidators.required(
                          'Selecione quem recebeu o pagamento',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    Semantics(
                      identifier: 'orderDetails.paymentDialog.cancel',
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    Semantics(
                      identifier: 'orderDetails.paymentDialog.submit',
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: WsColors.primary,
                          minimumSize: const Size(168, 40),
                        ),
                        onPressed: _submit,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Adicionar Pagamento'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
