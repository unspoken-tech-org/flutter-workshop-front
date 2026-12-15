import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/models/customer_device/customer_device_payment.dart';

/// Fundo do estado "pendente" (falta pagar) do card de pagamentos.
const Color paymentPendingBackground = WsColors.warningTint;

/// Borda do estado "pendente" (falta pagar) do card de pagamentos.
const Color paymentPendingBorder = WsColors.warningBorder;

/// Texto do estado "pendente" (falta pagar) do card de pagamentos.
const Color paymentPendingText = WsColors.warningText;

/// Ícone de cada forma de pagamento, compartilhado entre leitura e formulário.
extension PaymentTypeVisuals on PaymentType {
  IconData get icon => switch (this) {
    PaymentType.pix => Icons.pix,
    PaymentType.credito => Icons.credit_card,
    PaymentType.debito => Icons.credit_card_outlined,
    PaymentType.dinheiro => Icons.payments_outlined,
    PaymentType.outro => Icons.more_horiz,
  };
}

/// Rótulo curto e cores de cada categoria de pagamento.
extension PaymentCategoryVisuals on PaymentCategory {
  String get shortLabel => switch (this) {
    PaymentCategory.budgetFee => 'Taxa de orçamento',
    PaymentCategory.service => 'Serviço',
  };

  (Color bg, Color text) get colors => switch (this) {
    PaymentCategory.budgetFee => (paymentPendingBackground, paymentPendingText),
    PaymentCategory.service => (WsColors.primaryTint, WsColors.primary),
  };
}
