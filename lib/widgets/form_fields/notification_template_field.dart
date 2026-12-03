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

/// Controller que desenha os `{placeholders}` conhecidos como badges coloridas
/// inline. O valor (`text`) continua sendo o texto puro com `{...}`, então o
/// que é salvo na API e o limite de caracteres não mudam.
class NotificationTemplateController extends TextEditingController {
  NotificationTemplateController({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final source = text;
    final children = <InlineSpan>[];
    var cursor = 0;
    for (final match in _placeholderPattern.allMatches(source)) {
      final placeholder = NotificationPlaceholder.values
          .where((p) => p.key == match.group(1))
          .firstOrNull;
      if (placeholder == null) continue;
      if (match.start > cursor) {
        children.add(TextSpan(text: source.substring(cursor, match.start)));
      }
      final (background, foreground) = notificationPlaceholderColors(
        placeholder,
      );
      children.add(
        TextSpan(
          text: match.group(0),
          style: TextStyle(
            color: foreground,
            backgroundColor: background,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      cursor = match.end;
    }
    if (children.isEmpty) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    if (cursor < source.length) {
      children.add(TextSpan(text: source.substring(cursor)));
    }
    return TextSpan(style: style, children: children);
  }
}

/// Campo de mensagem com variáveis destacadas como badges inline.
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
