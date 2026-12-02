import 'package:flutter_workshop_front/core/format/br_format.dart';

/// Validates numeric and alphanumeric CNPJ check digits, mirroring
/// `CpfCnpjValidator` on the API.
///
/// The value is normalized to `[0-9A-Z]`; the first 12 positions accept digits
/// and letters and the last 2 (check digits) are digits only. A character is
/// worth its ASCII code minus 48, so `0-9` map to 0-9 and `A-Z` map to 17-42.
/// Documents with every character equal are rejected.
class CnpjValidator {
  static const int length = 14;
  static const int _baseLength = 12;
  static const int _asciiZero = 0x30;

  static const List<int> _firstWeights = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
  static const List<int> _secondWeights = [
    6,
    5,
    4,
    3,
    2,
    9,
    8,
    7,
    6,
    5,
    4,
    3,
    2,
  ];

  static bool isValid(String cnpj) {
    final normalized = BrFormat.normalizeDocument(cnpj);
    if (!_hasValidShape(normalized)) return false;
    if (normalized.split('').toSet().length == 1) return false;

    return _checkDigit(normalized, _firstWeights) ==
            _characterValue(normalized[12]) &&
        _checkDigit(normalized, _secondWeights) ==
            _characterValue(normalized[13]);
  }

  static bool _hasValidShape(String normalized) {
    if (normalized.length != length) return false;
    for (var i = 0; i < _baseLength; i++) {
      if (!_isUpperAlphanumeric(normalized.codeUnitAt(i))) return false;
    }
    return _isDigit(normalized.codeUnitAt(12)) &&
        _isDigit(normalized.codeUnitAt(13));
  }

  static int _checkDigit(String document, List<int> weights) {
    var sum = 0;
    for (var i = 0; i < weights.length; i++) {
      sum += _characterValue(document[i]) * weights[i];
    }
    final remainder = sum % 11;
    return remainder < 2 ? 0 : 11 - remainder;
  }

  static int _characterValue(String character) =>
      character.codeUnitAt(0) - _asciiZero;

  static bool _isDigit(int codeUnit) => codeUnit >= 0x30 && codeUnit <= 0x39;

  static bool _isUpperAlphanumeric(int codeUnit) =>
      _isDigit(codeUnit) || (codeUnit >= 0x41 && codeUnit <= 0x5A);
}
