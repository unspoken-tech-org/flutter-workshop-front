import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/settings/messages/notification_placeholder_insertion.dart';

void main() {
  group('insertNotificationPlaceholder', () {
    test('insere no cursor e reposiciona a seleção depois do token', () {
      final value = insertNotificationPlaceholder(
        text: 'Olá  mundo',
        selection: const TextSelection.collapsed(offset: 4),
        token: '{cliente}',
      );

      expect(value.text, 'Olá {cliente} mundo');
      expect(value.selection, const TextSelection.collapsed(offset: 13));
    });

    test('substitui a seleção atual', () {
      final value = insertNotificationPlaceholder(
        text: 'Olá Maria',
        selection: const TextSelection(baseOffset: 4, extentOffset: 9),
        token: '{cliente}',
      );

      expect(value.text, 'Olá {cliente}');
      expect(value.selection, const TextSelection.collapsed(offset: 13));
    });

    test('sem seleção válida adiciona ao final', () {
      final value = insertNotificationPlaceholder(
        text: 'Olá',
        selection: const TextSelection.collapsed(offset: -1),
        token: '{os}',
      );

      expect(value.text, 'Olá{os}');
      expect(value.selection, const TextSelection.collapsed(offset: 7));
    });
  });
}
