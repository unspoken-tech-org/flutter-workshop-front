// Classifies the term typed in the OS list and Nova OS customer searches,
// mirroring `ServiceOrderSearchQuery` on the API (decision 10, rule of 01/12).

import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter_workshop_front/core/validators/cnpj_validator.dart';

enum OrderSearchTokenKind {
  none,

  /// `AP-12`, `ap 12`: the physical device.
  physicalDevice,

  /// `OS-1`, `os 1`, `#1` or 1 to 7 digits: the order.
  serviceOrder,

  /// 8 or 9 digits (a phone ending with them) or 10 digits (the whole phone).
  phone,

  /// 11 digits: the whole phone or the CPF.
  phoneOrCpf,

  /// A valid CNPJ, numeric or alphanumeric.
  cnpj,

  /// Anything else: customer name, type or brand.
  general,
}

class ParsedOrderSearchToken {
  final OrderSearchTokenKind kind;
  final String normalizedLabel;
  final int? numericId;

  const ParsedOrderSearchToken({
    required this.kind,
    required this.normalizedLabel,
    this.numericId,
  });

  static final RegExp _deviceCode = RegExp(
    r'^ap[-\s]?(\d{1,9})$',
    caseSensitive: false,
  );
  static final RegExp _orderCode = RegExp(
    r'^(?:os[-\s]?|#)(\d{1,9})$',
    caseSensitive: false,
  );
  static final RegExp _orderNumber = RegExp(r'^\d{1,7}$');
  static final RegExp _separators = RegExp(r'[\s().\-/]');
  static final RegExp _onlyDigits = RegExp(r'^\d+$');
  static final RegExp _documentCharacters = RegExp(r'^[0-9A-Za-z\s.\-/]+$');

  factory ParsedOrderSearchToken.parse(String raw) {
    final term = raw.trim();
    if (term.isEmpty) {
      return const ParsedOrderSearchToken(
        kind: OrderSearchTokenKind.none,
        normalizedLabel: '',
      );
    }

    final device = _deviceCode.firstMatch(term);
    if (device != null) {
      final code = int.parse(device.group(1)!);
      return ParsedOrderSearchToken(
        kind: OrderSearchTokenKind.physicalDevice,
        normalizedLabel: 'AP-${code.toString().padLeft(4, '0')}',
        numericId: code,
      );
    }

    final order = _orderCode.firstMatch(term);
    if (order != null) return _order(order.group(1)!);
    if (_orderNumber.hasMatch(term)) return _order(term);

    final digits = term.replaceAll(_separators, '');
    if (_onlyDigits.hasMatch(digits)) {
      if (digits.length >= 8 && digits.length <= 10) {
        return ParsedOrderSearchToken(
          kind: OrderSearchTokenKind.phone,
          normalizedLabel: BrFormat.phone(digits),
        );
      }
      if (digits.length == 11) {
        return ParsedOrderSearchToken(
          kind: OrderSearchTokenKind.phoneOrCpf,
          normalizedLabel: digits,
        );
      }
    }

    if (_documentCharacters.hasMatch(term) && CnpjValidator.isValid(term)) {
      return ParsedOrderSearchToken(
        kind: OrderSearchTokenKind.cnpj,
        normalizedLabel: BrFormat.document(term),
      );
    }

    return ParsedOrderSearchToken(
      kind: OrderSearchTokenKind.general,
      normalizedLabel: term,
    );
  }

  static ParsedOrderSearchToken _order(String number) {
    final id = int.parse(number);
    return ParsedOrderSearchToken(
      kind: OrderSearchTokenKind.serviceOrder,
      normalizedLabel: 'OS-${id.toString().padLeft(4, '0')}',
      numericId: id,
    );
  }
}
