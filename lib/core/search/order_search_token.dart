// Parses the unified search token typed in OS/customer searches (AP-XXXX, OS-XXXX, #N).

enum OrderSearchTokenKind { none, physicalDevice, serviceOrder, general }

class ParsedOrderSearchToken {
  final OrderSearchTokenKind kind;
  final String normalizedLabel;
  final int? numericId;

  const ParsedOrderSearchToken({
    required this.kind,
    required this.normalizedLabel,
    this.numericId,
  });

  factory ParsedOrderSearchToken.parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const ParsedOrderSearchToken(
        kind: OrderSearchTokenKind.none,
        normalizedLabel: '',
      );
    }

    final apMatch = RegExp(
      r'^ap[-\s]?(\d+)$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (apMatch != null) {
      final code = int.tryParse(apMatch.group(1)!);
      if (code != null) {
        final padded = code.toString().padLeft(4, '0');
        return ParsedOrderSearchToken(
          kind: OrderSearchTokenKind.physicalDevice,
          normalizedLabel: 'AP-$padded',
          numericId: code,
        );
      }
    }

    final osMatch = RegExp(
      r'^(?:os[-\s]?|#)(\d+)$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (osMatch != null) {
      final number = int.tryParse(osMatch.group(1)!);
      if (number != null) {
        final padded = number.toString().padLeft(4, '0');
        return ParsedOrderSearchToken(
          kind: OrderSearchTokenKind.serviceOrder,
          normalizedLabel: 'OS-$padded',
          numericId: number,
        );
      }
    }

    if (RegExp(r'^\d+$').hasMatch(trimmed)) {
      final number = int.tryParse(trimmed);
      if (number != null) {
        final padded = number.toString().padLeft(4, '0');
        return ParsedOrderSearchToken(
          kind: OrderSearchTokenKind.serviceOrder,
          normalizedLabel: 'OS-$padded',
          numericId: number,
        );
      }
    }

    return ParsedOrderSearchToken(
      kind: OrderSearchTokenKind.general,
      normalizedLabel: trimmed,
    );
  }
}
