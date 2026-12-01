import 'package:flutter_workshop_front/core/format/br_format.dart';
import 'package:flutter/services.dart';

/// Masks a CPF (`000.000.000-00`) or a CNPJ (`XX.XXX.XXX/XXXX-00`) while the
/// user types, accepting the alphanumeric CNPJ.
///
/// The value is normalized to `[0-9A-Z]` (uppercase, no separators). Up to 11
/// characters without letters use the CPF mask; from the 12th character, or as
/// soon as a letter appears, the CNPJ mask applies. At most 14 characters are
/// kept; the selection stays collapsed at the end.
class CpfCnpjFormatter extends TextInputFormatter {
  static const int _cpfLength = 11;
  static const int _cnpjLength = 14;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final normalized = BrFormat.normalizeDocument(newValue.text);

    if (normalized.length > _cnpjLength) {
      return oldValue;
    }

    if (normalized.isEmpty) {
      return const TextEditingValue();
    }

    final result = _usesCpfMask(normalized)
        ? _formatCpf(normalized)
        : _formatCnpj(normalized);

    return newValue.copyWith(
      text: result,
      selection: TextSelection.collapsed(offset: result.length),
    );
  }

  bool _usesCpfMask(String normalized) =>
      normalized.length <= _cpfLength && !RegExp(r'[A-Z]').hasMatch(normalized);

  String _formatCpf(String value) {
    final length = value.length;

    if (length <= 3) return value;
    if (length <= 6) {
      return '${value.substring(0, 3)}.${value.substring(3)}';
    }
    if (length <= 9) {
      return '${value.substring(0, 3)}.${value.substring(3, 6)}.'
          '${value.substring(6)}';
    }
    return '${value.substring(0, 3)}.${value.substring(3, 6)}.'
        '${value.substring(6, 9)}-${value.substring(9)}';
  }

  String _formatCnpj(String value) {
    final length = value.length;

    if (length <= 2) return value;
    if (length <= 5) {
      return '${value.substring(0, 2)}.${value.substring(2)}';
    }
    if (length <= 8) {
      return '${value.substring(0, 2)}.${value.substring(2, 5)}.'
          '${value.substring(5)}';
    }
    if (length <= 12) {
      return '${value.substring(0, 2)}.${value.substring(2, 5)}.'
          '${value.substring(5, 8)}/${value.substring(8)}';
    }
    return '${value.substring(0, 2)}.${value.substring(2, 5)}.'
        '${value.substring(5, 8)}/${value.substring(8, 12)}-'
        '${value.substring(12)}';
  }
}
