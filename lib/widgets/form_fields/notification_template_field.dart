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

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_status_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_placeholder.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';
import 'package:flutter_workshop_front/widgets/form_fields/keyboard_reveal.dart';

/// Cores (fundo, texto) do chip de cada placeholder, do design system.
///
/// As variáveis são agrupadas por tipo (pessoa, OS, aparelho, valores,
/// textos e data), como no Stitch: tons soft distintos com o mesmo par
/// fundo/texto por grupo.
(Color, Color) notificationPlaceholderColors(
  NotificationPlaceholder p,
) => switch (p) {
  NotificationPlaceholder.customer => (WsColors.primaryTint, WsColors.primary),
  NotificationPlaceholder.order => (WsColors.violetTint, WsColors.violet),
  NotificationPlaceholder.device => (WsColors.infoTint, WsColors.info),
  NotificationPlaceholder.amount => (WsColors.successTint, WsColors.success),
  NotificationPlaceholder.balance => (WsColors.successTint, WsColors.success),
  NotificationPlaceholder.accessories => (WsColors.infoTint, WsColors.info),
  NotificationPlaceholder.defect => (WsColors.warningTint, WsColors.warning),
  NotificationPlaceholder.report => (WsColors.warningTint, WsColors.warning),
  NotificationPlaceholder.warranty => (
    WsStatusColors.novo.background,
    WsStatusColors.novo.foreground,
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

/// Caractere que ocupa o lugar de cada chip no texto exibido.
///
/// É o mesmo caractere que o Flutter usa para um [WidgetSpan], então o texto
/// do editor e o desenho batem 1:1 e o chip é um único caractere: atômico por
/// construção para cursor, seleção, Backspace e Delete.
const String notificationChipChar = '￼';

/// Controller do editor de mensagens com variáveis como chips inline.
///
/// Internamente, o [value] exibido troca cada `{placeholder}` conhecido por
/// [notificationChipChar] (desenhado como um chip [WidgetSpan]), e [_chips]
/// guarda, em ordem, qual placeholder cada caractere representa. A string
/// salva na API é sempre [templateText] (`{placeholders}` intactos); o
/// contador e o limite de caracteres contam essa string.
///
/// Use [templateText]/[templateSelection]/[setPlainText] fora do editor;
/// `text`/`selection` herdados são as coordenadas do texto exibido.
class NotificationTemplateController extends TextEditingController {
  NotificationTemplateController({String? text}) {
    _replacePlain(
      text ?? '',
      selection: const TextSelection.collapsed(offset: -1),
    );
  }

  List<NotificationPlaceholder> _chips = const [];

  /// Placeholders desenhados como chip, na ordem em que aparecem.
  List<NotificationPlaceholder> get chips => List.unmodifiable(_chips);

  /// A string pura do template, como é salva na API.
  String get templateText => _plainOf(value.text, _chips);

  /// Seleção atual em coordenadas de [templateText].
  TextSelection get templateSelection {
    final selection = value.selection;
    if (!selection.isValid) return selection;
    return selection.copyWith(
      baseOffset: _plainOffset(value.text, _chips, selection.baseOffset),
      extentOffset: _plainOffset(value.text, _chips, selection.extentOffset),
    );
  }

  /// Posiciona a seleção usando coordenadas de [templateText]; offsets dentro
  /// de um placeholder vão para o fim do chip.
  set templateSelection(TextSelection selection) {
    if (!selection.isValid) {
      super.value = value.copyWith(selection: selection);
      return;
    }
    final matches = findNotificationPlaceholders(templateText);
    super.value = value.copyWith(
      selection: selection.copyWith(
        baseOffset: _displayOffset(matches, selection.baseOffset),
        extentOffset: _displayOffset(matches, selection.extentOffset),
      ),
      composing: TextRange.empty,
    );
  }

  /// Substitui o texto inteiro a partir da string pura do template.
  ///
  /// Use quando o valor vem de fora do editor (template carregado, "Restaurar
  /// padrão"): o texto é a fonte da verdade, não um gesto do usuário.
  /// [selectionOffset] usa coordenadas de [templateText] (padrão: fim).
  void setPlainText(String text, {int? selectionOffset}) {
    final offset = (selectionOffset ?? text.length).clamp(0, text.length);
    _replacePlain(text, selection: TextSelection.collapsed(offset: offset));
  }

  /// Remove o chip de índice [index] (ordem de aparição) e deixa o cursor no
  /// lugar dele.
  void removeChipAt(int index) {
    final position = _chipPosition(value.text, index);
    if (position == null) return;
    value = TextEditingValue(
      text: value.text.replaceRange(position, position + 1, ''),
      selection: TextSelection.collapsed(offset: position),
    );
  }

  /// [templateText] que resultaria de aplicar [incoming] (sem aplicar).
  String templateTextFor(TextEditingValue incoming) =>
      _normalize(incoming).plain;

  @override
  set value(TextEditingValue newValue) {
    final result = _normalize(newValue);
    _chips = result.chips;
    super.value = result.value;
  }

  void _replacePlain(String plain, {required TextSelection selection}) {
    final display = _displayOf(plain);
    _chips = display.chips;
    super.value = TextEditingValue(
      text: display.text,
      selection: selection.isValid
          ? selection.copyWith(
              baseOffset: _displayOffset(display.matches, selection.baseOffset),
              extentOffset: _displayOffset(
                display.matches,
                selection.extentOffset,
              ),
            )
          : selection,
    );
  }

  ({TextEditingValue value, List<NotificationPlaceholder> chips, String plain})
  _normalize(TextEditingValue incoming) {
    final current = value;

    // Sem seleção válida o valor veio de uma troca programática
    // (`controller.text = ...`): o texto recebido é a string pura.
    if (!incoming.selection.isValid) {
      final plain = incoming.text.replaceAll(notificationChipChar, '');
      final display = _displayOf(plain);
      return (
        value: TextEditingValue(
          text: display.text,
          selection: incoming.selection,
        ),
        chips: display.chips,
        plain: plain,
      );
    }

    if (incoming.text == current.text) {
      return (value: incoming, chips: _chips, plain: templateText);
    }

    final edit = _locateEdit(current, incoming);
    final plainPrefix = _plainOf(current.text.substring(0, edit.start), _chips);
    final inserted = incoming.text
        .substring(edit.start, edit.newEnd)
        .replaceAll(notificationChipChar, '');
    final chipsBeforeSuffix = _countChips(current.text, 0, edit.oldEnd);
    final plainSuffix = _plainOf(
      current.text.substring(edit.oldEnd),
      _chips.sublist(chipsBeforeSuffix),
    );
    final plain = plainPrefix + inserted + plainSuffix;
    final display = _displayOf(plain);

    // Mapeia um offset do texto recebido para o novo texto exibido.
    final oldSuffixStart = _plainOffset(current.text, _chips, edit.oldEnd);
    int toPlain(int offset) {
      if (offset <= edit.start) {
        return _plainOffset(current.text, _chips, offset);
      }
      if (offset < edit.newEnd) {
        return plainPrefix.length +
            _countNonChips(incoming.text, edit.start, offset);
      }
      final oldOffset = math.min(
        edit.oldEnd + (offset - edit.newEnd),
        current.text.length,
      );
      return plainPrefix.length +
          inserted.length +
          (_plainOffset(current.text, _chips, oldOffset) - oldSuffixStart);
    }

    int map(int offset) => _displayOffset(display.matches, toPlain(offset));

    final selection = incoming.selection.copyWith(
      baseOffset: map(incoming.selection.baseOffset),
      extentOffset: map(incoming.selection.extentOffset),
    );

    var composing = TextRange.empty;
    final incomingComposing = incoming.composing;
    if (incomingComposing.isValid && !incomingComposing.isCollapsed) {
      final start = toPlain(incomingComposing.start);
      final end = toPlain(incomingComposing.end);
      // Só preserva a composição se nenhum chip nasceu/morreu dentro dela.
      final crossesChip = display.matches.any(
        (m) => m.start < end && m.end > start,
      );
      if (!crossesChip) {
        composing = TextRange(
          start: _displayOffset(display.matches, start),
          end: _displayOffset(display.matches, end),
        );
      }
    }

    return (
      value: TextEditingValue(
        text: display.text,
        selection: selection,
        composing: composing,
      ),
      chips: display.chips,
      plain: plain,
    );
  }

  /// Localiza a troca `[start, oldEnd)` → `[start, newEnd)` usando as seleções
  /// anterior e nova, para não confundir caracteres repetidos (ex.: dois chips
  /// seguidos). Cai no diff por prefixo/sufixo só sem pistas de seleção.
  static ({int start, int oldEnd, int newEnd}) _locateEdit(
    TextEditingValue current,
    TextEditingValue incoming,
  ) {
    final oldText = current.text;
    final newText = incoming.text;
    final oldSel = current.selection;
    final newSel = incoming.selection;
    bool matches(int start, int oldEnd, int newEnd) =>
        start >= 0 &&
        start <= oldEnd &&
        oldEnd <= oldText.length &&
        start <= newEnd &&
        newEnd <= newText.length &&
        newText.length - newEnd == oldText.length - oldEnd &&
        newText.startsWith(oldText.substring(0, start)) &&
        newText.endsWith(oldText.substring(oldEnd));

    if (oldSel.isValid) {
      final start = oldSel.start;
      final oldEnd = oldSel.end;
      // Digitar/colar substituindo a seleção (ou apagá-la).
      final newEnd = newText.length - (oldText.length - oldEnd);
      if (newSel.isValid &&
          newSel.isCollapsed &&
          newSel.baseOffset == newEnd &&
          matches(start, oldEnd, newEnd)) {
        return (start: start, oldEnd: oldEnd, newEnd: newEnd);
      }
      if (oldSel.isCollapsed && newSel.isValid && newSel.isCollapsed) {
        final removed = oldText.length - newText.length;
        final q = newSel.baseOffset;
        // Backspace (cursor recua) e Delete (cursor fica).
        if (removed > 0 && q == start - removed && matches(q, start, q)) {
          return (start: q, oldEnd: start, newEnd: q);
        }
        if (removed > 0 && q == start && matches(start, start + removed, q)) {
          return (start: start, oldEnd: start + removed, newEnd: start);
        }
      }
    }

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
      oldEnd: oldText.length - suffix,
      newEnd: newText.length - suffix,
    );
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final source = value.text;
    if (_chips.isEmpty) {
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
    var chipIndex = 0;
    for (var i = 0; i < source.length; i++) {
      if (source[i] != notificationChipChar) continue;
      addText(cursor, i);
      children.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: NotificationPlaceholderChip(placeholder: _chips[chipIndex]),
        ),
      );
      chipIndex++;
      cursor = i + 1;
    }
    addText(cursor, source.length);
    return TextSpan(style: style, children: children);
  }
}

({
  String text,
  List<NotificationPlaceholder> chips,
  List<NotificationPlaceholderMatch> matches,
})
_displayOf(String plain) {
  final matches = findNotificationPlaceholders(plain);
  final buffer = StringBuffer();
  var cursor = 0;
  for (final match in matches) {
    buffer
      ..write(plain.substring(cursor, match.start))
      ..write(notificationChipChar);
    cursor = match.end;
  }
  buffer.write(plain.substring(cursor));
  return (
    text: buffer.toString(),
    chips: [for (final m in matches) m.placeholder],
    matches: matches,
  );
}

String _plainOf(String display, List<NotificationPlaceholder> chips) {
  final buffer = StringBuffer();
  var chipIndex = 0;
  for (var i = 0; i < display.length; i++) {
    final char = display[i];
    if (char == notificationChipChar && chipIndex < chips.length) {
      buffer.write(chips[chipIndex++].token);
    } else if (char != notificationChipChar) {
      buffer.write(char);
    }
  }
  return buffer.toString();
}

int _plainOffset(
  String display,
  List<NotificationPlaceholder> chips,
  int offset,
) {
  var plain = 0;
  var chipIndex = 0;
  final end = math.min(offset, display.length);
  for (var i = 0; i < end; i++) {
    if (display[i] == notificationChipChar && chipIndex < chips.length) {
      plain += chips[chipIndex++].token.length;
    } else {
      plain++;
    }
  }
  return plain;
}

/// Converte um offset da string pura para o texto exibido; offsets dentro de
/// um placeholder vão para o fim do chip.
int _displayOffset(List<NotificationPlaceholderMatch> matches, int plain) {
  var display = plain;
  for (final match in matches) {
    if (match.end <= plain) {
      display -= match.end - match.start - 1;
    } else if (match.start < plain) {
      display -= plain - match.start - 1;
    }
  }
  return display;
}

int _countChips(String display, int start, int end) {
  var count = 0;
  for (var i = start; i < end; i++) {
    if (display[i] == notificationChipChar) count++;
  }
  return count;
}

int _countNonChips(String display, int start, int end) =>
    (end - start) - _countChips(display, start, end);

int? _chipPosition(String display, int index) {
  var count = 0;
  for (var i = 0; i < display.length; i++) {
    if (display[i] != notificationChipChar) continue;
    if (count == index) return i;
    count++;
  }
  return null;
}

/// Largura, a partir da borda direita do chip, da área que remove o chip.
const double notificationChipRemoveHitWidth = 20;

/// Chip de uma variável dentro do texto do editor, com `×` à direita.
///
/// O `×` é só desenho: o toque é tratado por [NotificationTemplateField], que
/// sobrepõe uma área de toque ao lado direito de cada chip (um gesto dentro do
/// [WidgetSpan] perderia para o detector de seleção do campo).
class NotificationPlaceholderChip extends StatelessWidget {
  const NotificationPlaceholderChip({super.key, required this.placeholder});

  final NotificationPlaceholder placeholder;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = notificationPlaceholderColors(placeholder);
    final chip = Container(
      margin: const EdgeInsets.symmetric(horizontal: 1),
      padding: const EdgeInsets.only(
        left: WsSpacing.sm,
        right: WsSpacing.xs,
        top: 2,
        bottom: 2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WsRadius.xs),
        border: Border.all(color: foreground.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: WsSpacing.xs,
        children: [
          Text(
            placeholder.key,
            style: WsTextStyles.labelMd.copyWith(
              fontFamily: WsFonts.mono,
              color: foreground,
            ),
          ),
          Icon(Icons.close, size: 12, color: foreground),
        ],
      ),
    );
    if (!WsTouchTarget.isMobile(context)) return chip;
    // A linha do texto cresce com o chip: a área do `×` (44×44) cabe inteira
    // nele e nunca cobre o texto ao lado.
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: WsTouchTarget.minSize,
        minHeight: WsTouchTarget.minSize,
      ),
      child: Center(widthFactor: 1, heightFactor: 1, child: chip),
    );
  }
}

/// Recusa edições que deixariam [NotificationTemplateController.templateText]
/// maior que [maxLength] (o limite conta a string salva, não o texto exibido).
class _TemplateLengthFormatter extends TextInputFormatter {
  _TemplateLengthFormatter(this.controller, this.maxLength);

  final NotificationTemplateController controller;
  final int maxLength;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length <= oldValue.text.length) return newValue;
    final length = controller.templateTextFor(newValue).length;
    return length > maxLength && length > controller.templateText.length
        ? oldValue
        : newValue;
  }
}

/// Campo de mensagem com variáveis editáveis como chips inline.
///
/// O texto salvo continua sendo a string pura com `{placeholders}`
/// ([NotificationTemplateController.templateText]), única fonte para prévia,
/// limite de caracteres e API. Cada chip tem um `×` próprio: sobre o lado
/// direito de cada chip visível fica uma área de toque com `Semantics`
/// `<id>.chip.<i>.<key>` que remove aquela ocorrência. Fora dela, toque,
/// cursor e seleção seguem o campo normal. Reutilizado por Configurações →
/// Mensagens e pelo modal "Marcar OS como Pronto" (mensagem pontual).
class NotificationTemplateField extends StatefulWidget {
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

  /// Recebe sempre [NotificationTemplateController.templateText].
  final ValueChanged<String>? onChanged;
  final int maxLines;

  @override
  State<NotificationTemplateField> createState() =>
      _NotificationTemplateFieldState();
}

class _NotificationTemplateFieldState extends State<NotificationTemplateField> {
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _fieldKey = GlobalKey();

  /// Área do `×` de cada chip (índice = ordem do chip), em coordenadas do
  /// [Stack]; `null` quando o chip está fora da área visível do campo.
  List<Rect?> _removeAreas = const [];
  bool _syncScheduled = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_scheduleSync);
  }

  @override
  void didUpdateWidget(NotificationTemplateField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_scheduleSync);
      widget.controller.addListener(_scheduleSync);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_scheduleSync);
    super.dispose();
  }

  void _removeChip(int index) {
    widget.controller.removeChipAt(index);
    widget.onChanged?.call(widget.controller.templateText);
  }

  /// Recalcula as áreas depois do layout do frame atual (texto, rolagem ou
  /// tamanho mudaram).
  void _scheduleSync() {
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (!mounted) return;
      final areas = _computeRemoveAreas();
      if (!listEquals(areas, _removeAreas)) {
        setState(() => _removeAreas = areas);
      }
    });
  }

  List<Rect?> _computeRemoveAreas() {
    final stack = _stackKey.currentContext?.findRenderObject();
    final field = _fieldKey.currentContext?.findRenderObject();
    if (stack is! RenderBox || field == null || !stack.hasSize) return const [];
    final editable = _findRenderEditable(field);
    if (editable == null || !editable.hasSize) return const [];

    final hitWidth = WsTouchTarget.isMobile(context)
        ? WsTouchTarget.minSize
        : notificationChipRemoveHitWidth;
    final text = widget.controller.value.text;
    final visible = Offset.zero & editable.size;
    final areas = <Rect?>[];
    for (var i = 0; i < text.length; i++) {
      if (text[i] != notificationChipChar) continue;
      final boxes = editable.getBoxesForSelection(
        TextSelection(baseOffset: i, extentOffset: i + 1),
      );
      if (boxes.isEmpty) {
        areas.add(null);
        continue;
      }
      final chip = boxes.first.toRect();
      final hit = Rect.fromLTRB(
        math.max(chip.left, chip.right - hitWidth),
        chip.top,
        chip.right,
        chip.bottom,
      ).intersect(visible);
      if (hit.width <= 0 || hit.height <= 0) {
        areas.add(null);
        continue;
      }
      final origin = editable.localToGlobal(hit.topLeft, ancestor: stack);
      areas.add(origin & hit.size);
    }
    return areas;
  }

  static RenderEditable? _findRenderEditable(RenderObject root) {
    if (root is RenderEditable) return root;
    RenderEditable? found;
    root.visitChildren((child) {
      found ??= _findRenderEditable(child);
    });
    return found;
  }

  @override
  Widget build(BuildContext context) {
    _scheduleSync();
    final chips = widget.controller.chips;
    final headerLabel = widget.headerLabel;
    final counter = _LengthCounter(
      controller: widget.controller,
      maxLength: widget.maxLength,
    );
    return KeyboardRevealTarget(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (headerLabel != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: WsSpacing.md,
              children: [
                Expanded(
                  child: Text(
                    headerLabel,
                    style: WsTextStyles.bodySm.copyWith(
                      fontWeight: FontWeight.w500,
                      color: WsColors.textPrimary,
                    ),
                  ),
                ),
                counter,
              ],
            ),
            const SizedBox(height: 6),
          ],
          NotificationListener<ScrollNotification>(
            onNotification: (_) {
              _scheduleSync();
              return false;
            },
            child: Stack(
              key: _stackKey,
              children: [
                KeyedSubtree(
                  key: _fieldKey,
                  child: CustomTextField(
                    semanticsIdentifier: widget.semanticsIdentifier,
                    headerLabel: null,
                    controller: widget.controller,
                    focusNode: widget.focusNode,
                    // No celular a linha cresce até a altura do chip (44px).
                    strutStyle: WsTouchTarget.isMobile(context)
                        ? StrutStyle.disabled
                        : null,
                    maxLines: WsTouchTarget.isMobile(context)
                        ? widget.maxLines + 2
                        : widget.maxLines,
                    inputFormatters: [
                      _TemplateLengthFormatter(
                        widget.controller,
                        widget.maxLength,
                      ),
                    ],
                    hintText: widget.hintText,
                    onChanged: widget.onChanged == null
                        ? null
                        : (_) =>
                              widget.onChanged!(widget.controller.templateText),
                  ),
                ),
                for (
                  var i = 0;
                  i < _removeAreas.length && i < chips.length;
                  i++
                )
                  if (_removeAreas[i] case final area?)
                    Positioned.fromRect(
                      rect: area,
                      child: _ChipRemoveTarget(
                        semanticsIdentifier:
                            '${widget.semanticsIdentifier}.chip.$i.${chips[i].key}',
                        label: 'Remover ${chips[i].label}',
                        onRemove: () => _removeChip(i),
                      ),
                    ),
              ],
            ),
          ),
          if (headerLabel == null) ...[
            const SizedBox(height: WsSpacing.sm),
            Align(alignment: Alignment.centerRight, child: counter),
          ],
        ],
      ),
    );
  }
}

class _LengthCounter extends StatelessWidget {
  const _LengthCounter({required this.controller, required this.maxLength});

  final NotificationTemplateController controller;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, _, _) {
        final length = controller.templateText.length;
        return Text(
          '$length/$maxLength',
          textAlign: TextAlign.end,
          style: WsTextStyles.labelMd.copyWith(
            fontFamily: WsFonts.mono,
            color: length > maxLength ? WsColors.danger : WsColors.textMuted,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
      },
    );
  }
}

/// Área de toque transparente sobre o `×` de um chip.
class _ChipRemoveTarget extends StatelessWidget {
  const _ChipRemoveTarget({
    required this.semanticsIdentifier,
    required this.label,
    required this.onRemove,
  });

  final String semanticsIdentifier;
  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsIdentifier,
      button: true,
      label: label,
      onTap: onRemove,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onRemove,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
