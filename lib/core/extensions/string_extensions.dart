extension StringExtension on String {
  /// Primeira letra maiúscula. Palavra que já tem maiúscula no meio é grafia
  /// de marca (`iPhone`, `eMachines`) e fica como está.
  String get capitalizeFirst {
    if (isEmpty) return this;
    final restOfFirstWord = substring(1).split(' ').first;
    if (restOfFirstWord != restOfFirstWord.toLowerCase()) return this;
    return this[0].toUpperCase() + substring(1);
  }

  String get capitalizeAll {
    if (isEmpty) return this;
    return toUpperCase();
  }

  String get capitalizeAllWords {
    if (isEmpty) return this;
    return split(' ').map((e) => e.capitalizeFirst).join(' ');
  }

  double fromCurrency() {
    final value = replaceAll(
      ' ',
      '',
    ).replaceAll('R\$', '').replaceAll('.', '').replaceAll(',', '.');

    return double.tryParse(value) ?? 0;
  }
}
