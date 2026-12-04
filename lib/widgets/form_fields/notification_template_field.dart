// The inline-chip editing model in this file is adapted from the
// `textfield_tags` package (https://github.com/eyoeldefare/textfield_tags),
// whose controller and tag-removal behavior inspired this implementation.
// The package itself is not a dependency: only the needed ideas were
// reimplemented for chips that live inline, mixed with free text.
//
// MIT License
//
// Copyright (c) 2020 Eyoel Defare
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_placeholder.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

/// Cores (fundo, texto) do chip de cada placeholder.
(Color, Color) notificationPlaceholderColors(NotificationPlaceholder p) =>
    switch (p) {
      NotificationPlaceholder.customer => (
        const Color(0xFFE0ECFF),
        const Color(0xFF1D4ED8),
      ),
      NotificationPlaceholder.order => (
        const Color(0xFFEDE7FE),
        const Color(0xFF6D28D9),
      ),
      NotificationPlaceholder.device => (
        const Color(0xFFE6F6EC),
        const Color(0xFF15803D),
      ),
      NotificationPlaceholder.amount => (
        const Color(0xFFFFF1DB),
        const Color(0xFFB45309),
      ),
      NotificationPlaceholder.balance => (
        const Color(0xFFFDE7EF),
        const Color(0xFFBE185D),
      ),
    };

final RegExp _placeholderPattern = RegExp(r'\{([a-z]+)\}');

/// Ocorrência de um placeholder conhecido dentro de um texto de template.
typedef NotificationPlaceholderMatch = ({
  NotificationPlaceholder placeholder,
  int start,
  int end,
});

/// Encontra todas as ocorrências de placeholders conhecidos em [source].
List<NotificationPlaceholderMatch> findNotificationPlaceholders(String source) {
  final matches = <NotificationPlaceholderMatch>[];
  for (final match in _placeholderPattern.allMatches(source)) {
    final placeholder = NotificationPlaceholder.values
        .where((p) => p.key == match.group(1))
        .firstOrNull;
    if (placeholder == null) continue;
    matches.add((placeholder: placeholder, start: match.start, end: match.end));
  }
  return matches;
}

/// Controller do editor de mensagens com variáveis inline.
///
/// O valor (`text`) continua sendo a string pura salva na API, com os
/// `{placeholders}` intactos, mas cada placeholder conhecido é desenhado como
/// um chip colorido no meio do texto livre. O chip é atômico:
///
/// * o cursor nunca fica dentro dele (setas, clique e seleções são ajustados
///   para as bordas do chip);
/// * Backspace/Delete encostados nele removem o chip inteiro;
/// * digitar ou colar sobre um trecho de chip substitui o chip inteiro.
///
/// A adaptação vem do `textfield_tags`, onde os chips ficam separados do texto;
/// aqui eles vivem em posições arbitrárias do mesmo texto.
class NotificationTemplateController extends TextEditingController {
  NotificationTemplateController({super.text});

  static const TextStyle _hiddenBraceStyle = TextStyle(
    fontSize: 0.01,
    color: Colors.transparent,
  );

  /// Substitui o texto inteiro sem aplicar a atomicidade dos chips.
  ///
  /// Use quando o valor vem de fora do editor (template carregado, "Restaurar
  /// padrão"): nesse caso o texto é a fonte da verdade, não um gesto do
  /// usuário.
  void setPlainText(String text, {int? selectionOffset}) {
    final offset = selectionOffset ?? text.length;
    final clamped = offset < 0
        ? 0
        : (offset > text.length ? text.length : offset);
    super.value = TextEditingValue(
      text: text,
      selection: _snapSelection(
        selection: TextSelection.collapsed(offset: clamped),
        previous: const TextSelection.collapsed(offset: -1),
        text: text,
      ),
    );
  }

  @override
  set value(TextEditingValue newValue) {
    super.value = _normalizeValue(newValue);
  }

  TextEditingValue _normalizeValue(TextEditingValue incoming) {
    // Edições de usuário sempre trazem seleção válida. Sem ela, o valor veio
    // de uma troca programática (`controller.text = ...`): respeite o texto
    // como fonte da verdade em vez de tratar a diferença como edição.
    if (!incoming.selection.isValid) return incoming;

    final current = value;

    if (incoming.text == current.text) {
      final snapped = _snapSelection(
        selection: incoming.selection,
        previous: current.selection,
        text: current.text,
      );
      if (snapped == incoming.selection) return incoming;
      return incoming.copyWith(selection: snapped);
    }

    final placeholders = findNotificationPlaceholders(current.text);
    if (placeholders.isEmpty) return incoming;

    final change = _textChange(current.text, incoming.text);
    final expanded = _expandToPlaceholders(
      placeholders,
      change.start,
      change.end,
    );
    if (expanded.start == change.start && expanded.end == change.end) {
      return incoming;
    }

    final normalizedText = current.text.replaceRange(
      expanded.start,
      expanded.end,
      change.inserted,
    );
    final mappedSelection = _mapSelection(
      incoming.selection,
      changeStart: change.start,
      changeEnd: change.end,
      replacedStart: expanded.start,
      insertedLength: change.inserted.length,
    );
    final snapped = _snapSelection(
      selection: mappedSelection,
      previous: current.selection,
      text: normalizedText,
    );
    return TextEditingValue(
      text: normalizedText,
      selection: snapped.isValid
          ? snapped
          : TextSelection.collapsed(offset: normalizedText.length),
      composing: TextRange.empty,
    );
  }

  /// Descreve a menor troca `[start, end)` do texto antigo que produziu o
  /// texto novo, junto do trecho inserido.
  ({int start, int end, String inserted}) _textChange(
    String oldText,
    String newText,
  ) {
    final maxPrefix = math.min(oldText.length, newText.length);
    var prefix = 0;
    while (prefix < maxPrefix &&
        oldText.codeUnitAt(prefix) == newText.codeUnitAt(prefix)) {
      prefix++;
    }

    final maxSuffix = math.min(
      oldText.length - prefix,
      newText.length - prefix,
    );
    var suffix = 0;
    while (suffix < maxSuffix &&
        oldText.codeUnitAt(oldText.length - 1 - suffix) ==
            newText.codeUnitAt(newText.length - 1 - suffix)) {
      suffix++;
    }

    return (
      start: prefix,
      end: oldText.length - suffix,
      inserted: newText.substring(prefix, newText.length - suffix),
    );
  }

  /// Cresce `[start, end)` até cobrir inteiros os chips que ele encosta.
  ({int start, int end}) _expandToPlaceholders(
    List<NotificationPlaceholderMatch> placeholders,
    int start,
    int end,
  ) {
    var expandedStart = start;
    var expandedEnd = end;
    var grew = true;
    while (grew) {
      grew = false;
      for (final placeholder in placeholders) {
        if (placeholder.start < expandedEnd &&
            placeholder.end > expandedStart) {
          if (placeholder.start < expandedStart) {
            expandedStart = placeholder.start;
            grew = true;
          }
          if (placeholder.end > expandedEnd) {
            expandedEnd = placeholder.end;
            grew = true;
          }
        }
      }
    }
    return (start: expandedStart, end: expandedEnd);
  }

  /// Reposiciona a seleção do texto novo para o texto normalizado.
  TextSelection _mapSelection(
    TextSelection selection, {
    required int changeStart,
    required int changeEnd,
    required int replacedStart,
    required int insertedLength,
  }) {
    final newChangeEnd = replacedStart + insertedLength;
    if (!selection.isValid) {
      return TextSelection.collapsed(offset: newChangeEnd);
    }

    int map(int offset) {
      if (offset <= changeStart) {
        return offset < replacedStart ? offset : replacedStart;
      }
      if (offset >= changeEnd) {
        return offset + (newChangeEnd - changeEnd);
      }
      final withinInserted = offset - changeStart;
      return replacedStart +
          (withinInserted > insertedLength ? insertedLength : withinInserted);
    }

    return TextSelection(
      baseOffset: map(selection.baseOffset),
      extentOffset: map(selection.extentOffset),
      affinity: selection.affinity,
      isDirectional: selection.isDirectional,
    );
  }

  /// Impede que o cursor entre num chip e cresce seleções parciais.
  TextSelection _snapSelection({
    required TextSelection selection,
    required TextSelection previous,
    required String text,
  }) {
    if (!selection.isValid) return selection;
    final placeholders = findNotificationPlaceholders(text);
    if (placeholders.isEmpty) return selection;

    if (!selection.isCollapsed) {
      final expanded = _expandToPlaceholders(
        placeholders,
        selection.start,
        selection.end,
      );
      if (expanded.start == selection.start && expanded.end == selection.end) {
        return selection;
      }
      final reversed = selection.baseOffset > selection.extentOffset;
      return TextSelection(
        baseOffset: reversed ? expanded.end : expanded.start,
        extentOffset: reversed ? expanded.start : expanded.end,
        affinity: selection.affinity,
        isDirectional: selection.isDirectional,
      );
    }

    final offset = selection.baseOffset;
    for (final placeholder in placeholders) {
      if (offset > placeholder.start && offset < placeholder.end) {
        final previousOffset = previous.isValid ? previous.baseOffset : offset;
        final int target;
        if (offset < previousOffset) {
          target = placeholder.start;
        } else if (offset > previousOffset) {
          target = placeholder.end;
        } else {
          target = offset - placeholder.start <= placeholder.end - offset
              ? placeholder.start
              : placeholder.end;
        }
        return TextSelection.collapsed(
          offset: target,
          affinity: selection.affinity,
        );
      }
    }
    return selection;
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final source = text;
    final matches = findNotificationPlaceholders(source);
    if (matches.isEmpty) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    final children = <InlineSpan>[];
    final composing = withComposing ? value.composing : TextRange.empty;
    void addText(int start, int end) {
      if (start >= end) return;
      if (composing.isValid &&
          !composing.isCollapsed &&
          composing.start < end &&
          composing.end > start) {
        final composingStart = math.max(start, composing.start);
        final composingEnd = math.min(end, composing.end);
        if (composingStart > start) {
          children.add(TextSpan(text: source.substring(start, composingStart)));
        }
        children.add(
          TextSpan(
            text: source.substring(composingStart, composingEnd),
            style: const TextStyle(decoration: TextDecoration.underline),
          ),
        );
        if (composingEnd < end) {
          children.add(TextSpan(text: source.substring(composingEnd, end)));
        }
        return;
      }
      children.add(TextSpan(text: source.substring(start, end)));
    }

    var cursor = 0;
    for (final match in matches) {
      addText(cursor, match.start);
      final (background, foreground) = notificationPlaceholderColors(
        match.placeholder,
      );
      children.add(const TextSpan(text: '{', style: _hiddenBraceStyle));
      children.add(
        TextSpan(
          text: match.placeholder.key,
          style: TextStyle(
            color: foreground,
            backgroundColor: background,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      );
      children.add(const TextSpan(text: '}', style: _hiddenBraceStyle));
      cursor = match.end;
    }
    addText(cursor, source.length);
    return TextSpan(style: style, children: children);
  }
}

/// Campo de mensagem com variáveis editáveis como chips inline.
///
/// O texto salvo continua sendo a string pura com `{placeholders}`; o valor do
/// [controller] é a única fonte para prévia, limite de caracteres e API.
/// Reutilizado por Configurações → Mensagens e pelo modal "Marcar OS como
/// Pronto" (mensagem pontual).
class NotificationTemplateField extends StatelessWidget {
  const NotificationTemplateField({
    super.key,
    required this.controller,
    required this.semanticsIdentifier,
    required this.maxLength,
    this.headerLabel,
    this.hintText,
    this.focusNode,
    this.onChanged,
    this.maxLines = 5,
  });

  final NotificationTemplateController controller;
  final String semanticsIdentifier;
  final int maxLength;
  final String? headerLabel;
  final String? hintText;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      semanticsIdentifier: semanticsIdentifier,
      headerLabel: headerLabel,
      controller: controller,
      focusNode: focusNode,
      maxLines: maxLines,
      maxLength: maxLength,
      hintText: hintText,
      onChanged: onChanged,
    );
  }
}
