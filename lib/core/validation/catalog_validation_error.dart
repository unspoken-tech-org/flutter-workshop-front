import 'package:flutter_workshop_front/core/result/app_failure.dart';

final _catalogSegmentPattern = RegExp(
  r"^(Tipo|Marca|Modelo) '.*' não existe no catálogo",
);

/// Mensagem amigável quando o salvamento (Opção B) rejeita tipo, marca ou
/// modelo inexistente no catálogo (`400 VALIDATION_ERROR` / `erro.validacao`).
///
/// O backend envia trechos separados por `"; "` no formato fixo
/// `"<Campo> '<valor>' não existe no catálogo; selecione ou crie pelo campo"`.
/// Só trechos nesse formato são reconhecidos; o campo vem do prefixo, nunca do
/// valor entre aspas.
///
/// Devolve `null` para as demais falhas, preservando a mensagem normal.
String? catalogValidationErrorMessage(AppFailure failure) {
  if (failure is! ValidationFailure) return null;
  final code = failure.code.toLowerCase();
  if (code != 'erro.validacao' && code != 'validation_error') return null;

  final fields = <String>{};
  for (final segment in failure.message.split('; ')) {
    final match = _catalogSegmentPattern.firstMatch(segment.trim());
    if (match == null) continue;
    fields.add(match.group(1)!);
  }
  if (fields.isEmpty) return null;

  if (fields.length == 1) {
    final field = fields.single;
    return '$field não existe no catálogo. '
        'Selecione ou crie o item pelo campo correspondente no formulário.';
  }
  final ordered = fields.toList();
  final list = ordered.length == 2
      ? '${ordered[0]} e ${ordered[1]}'
      : '${ordered.sublist(0, ordered.length - 1).join(', ')} e ${ordered.last}';
  return '$list não existem no catálogo. '
      'Selecione ou crie cada item pelo campo correspondente no formulário.';
}
