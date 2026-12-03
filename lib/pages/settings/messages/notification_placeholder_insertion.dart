import 'package:flutter/services.dart';

/// Insere [token] no texto, substituindo a seleção atual.
///
/// Sem seleção válida (campo ainda não focado), o token vai para o fim do
/// texto; com o cursor posicionado, vai exatamente na posição do cursor.
TextEditingValue insertNotificationPlaceholder({
  required String text,
  required TextSelection selection,
  required String token,
}) {
  final int start;
  final int end;

  if (selection.isValid) {
    start = _clamp(selection.start, text.length);
    end = _clamp(selection.end, text.length);
  } else {
    start = text.length;
    end = text.length;
  }

  final newText = text.replaceRange(start, end, token);
  return TextEditingValue(
    text: newText,
    selection: TextSelection.collapsed(offset: start + token.length),
  );
}

int _clamp(int value, int max) {
  if (value < 0) return 0;
  if (value > max) return max;
  return value;
}
