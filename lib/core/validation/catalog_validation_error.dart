import 'package:flutter_workshop_front/core/result/app_failure.dart';

final _catalogPattern = RegExp(r'cat[aá]logo|catalog', caseSensitive: false);
final _typePattern = RegExp(r'\btipo\b|\btype\b', caseSensitive: false);
final _brandPattern = RegExp(r'\bmarca\b|\bbrand\b', caseSensitive: false);
final _modelPattern = RegExp(r'\bmodelo\b|\bmodel\b', caseSensitive: false);

/// Mensagem amigável quando o salvamento (Opção B) rejeita tipo, marca ou
/// modelo inexistente no catálogo (`400 VALIDATION_ERROR` / `erro.validacao`).
///
/// Devolve `null` para as demais falhas, preservando a mensagem normal.
String? catalogValidationErrorMessage(AppFailure failure) {
  if (failure is! ValidationFailure) return null;
  final code = failure.code.toLowerCase();
  if (code != 'erro.validacao' && code != 'validation_error') return null;

  final message = failure.message;
  final mentionsCatalog = _catalogPattern.hasMatch(message);
  final fields = <String>[
    if (_typePattern.hasMatch(message)) 'Tipo',
    if (_brandPattern.hasMatch(message)) 'Marca',
    if (_modelPattern.hasMatch(message)) 'Modelo',
  ];
  if (!mentionsCatalog && fields.isEmpty) return null;

  if (fields.isEmpty) {
    return 'Um item do catálogo não existe mais. '
        'Selecione ou crie o item pelo campo correspondente no formulário.';
  }
  if (fields.length == 1) {
    final field = fields.single;
    return '$field não existe no catálogo. '
        'Selecione ou crie o item pelo campo correspondente no formulário.';
  }
  final list = fields.length == 2
      ? '${fields[0]} e ${fields[1]}'
      : '${fields.sublist(0, fields.length - 1).join(', ')} e ${fields.last}';
  return '$list não existem no catálogo. '
      'Selecione ou crie cada item pelo campo correspondente no formulário.';
}
