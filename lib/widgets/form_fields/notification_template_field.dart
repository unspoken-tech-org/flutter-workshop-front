import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_placeholder.dart';
import 'package:flutter_workshop_front/widgets/form_fields/custom_text_field.dart';

/// Cores (fundo, texto) do badge de cada placeholder.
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

/// Controller que desenha os `{placeholders}` conhecidos como badges coloridas
/// inline sem exibir as chaves `{}`. O valor (`text`) continua sendo o texto
/// puro com `{...}`, então o que é salvo na API e o limite de caracteres não
/// mudam.
class NotificationTemplateController extends TextEditingController {
  NotificationTemplateController({super.text});

  static const TextStyle _hiddenBraceStyle = TextStyle(
    fontSize: 0.01,
    color: Colors.transparent,
  );

  /// Remove exatamente o placeholder no intervalo `[start, end)`.
  void removePlaceholderRange(int start, int end) {
    final source = text;
    if (start < 0 || end > source.length || start >= end) return;
    final nextText = source.replaceRange(start, end, '');
    value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: start),
    );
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
    var cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        children.add(TextSpan(text: source.substring(cursor, match.start)));
      }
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
          ),
        ),
      );
      children.add(const TextSpan(text: '}', style: _hiddenBraceStyle));
      cursor = match.end;
    }
    if (cursor < source.length) {
      children.add(TextSpan(text: source.substring(cursor)));
    }
    return TextSpan(style: style, children: children);
  }
}

/// Campo de mensagem com variáveis destacadas como badges inline (sem `{}`)
/// e lista de badges removíveis (`×`) sincronizadas com o texto.
///
/// Reutilizado por Configurações → Mensagens e pelo modal "Marcar OS como
/// Pronto" (mensagem pontual). Recebe um [NotificationTemplateController].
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

  void _removeMatch(NotificationPlaceholderMatch match) {
    controller.removePlaceholderRange(match.start, match.end);
    onChanged?.call(controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        CustomTextField(
          semanticsIdentifier: semanticsIdentifier,
          headerLabel: headerLabel,
          controller: controller,
          focusNode: focusNode,
          maxLines: maxLines,
          maxLength: maxLength,
          hintText: hintText,
          onChanged: onChanged,
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final matches = findNotificationPlaceholders(value.text);
            if (matches.isEmpty) return const SizedBox.shrink();
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < matches.length; i++)
                  _RemovablePlaceholderBadge(
                    match: matches[i],
                    semanticsIdentifier:
                        '$semanticsIdentifier.badge.$i.${matches[i].placeholder.key}',
                    onRemove: () => _removeMatch(matches[i]),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _RemovablePlaceholderBadge extends StatelessWidget {
  const _RemovablePlaceholderBadge({
    required this.match,
    required this.semanticsIdentifier,
    required this.onRemove,
  });

  final NotificationPlaceholderMatch match;
  final String semanticsIdentifier;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = notificationPlaceholderColors(
      match.placeholder,
    );
    return Container(
      padding: const EdgeInsets.only(left: 8, right: 4, top: 3, bottom: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text(
            match.placeholder.key,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
          Semantics(
            identifier: semanticsIdentifier,
            button: true,
            label: 'Remover ${match.placeholder.label}',
            child: Tooltip(
              message: 'Remover ${match.placeholder.label}',
              child: InkWell(
                onTap: onRemove,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.close, size: 14, color: foreground),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
