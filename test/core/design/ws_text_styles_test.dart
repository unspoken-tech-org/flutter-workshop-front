import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';

void main() {
  group('ws_text_styles_option_b_scale', () {
    test('pageTitle, sectionTitle e cardTitle em w700', () {
      expect(WsTextStyles.pageTitle.fontSize, 28);
      expect(WsTextStyles.pageTitle.fontWeight, FontWeight.w700);
      expect(WsTextStyles.pageTitle.height, 1.25);

      expect(WsTextStyles.sectionTitle.fontSize, 21);
      expect(WsTextStyles.sectionTitle.fontWeight, FontWeight.w700);
      expect(WsTextStyles.sectionTitle.height, 1.3);

      expect(WsTextStyles.cardTitle.fontSize, 17);
      expect(WsTextStyles.cardTitle.fontWeight, FontWeight.w700);
      expect(WsTextStyles.cardTitle.height, 1.35);
    });

    test('fieldLabel, body e bodySmall com a escala ampliada', () {
      expect(WsTextStyles.fieldLabel.fontSize, 13.5);
      expect(WsTextStyles.fieldLabel.fontWeight, FontWeight.w600);
      expect(WsTextStyles.fieldLabel.height, 1.35);

      expect(WsTextStyles.body.fontSize, 15);
      expect(WsTextStyles.body.fontWeight, FontWeight.w400);
      expect(WsTextStyles.body.height, 1.45);

      expect(WsTextStyles.bodySmall.fontSize, 14);
      expect(WsTextStyles.bodySmall.fontWeight, FontWeight.w400);
      expect(WsTextStyles.bodySmall.height, 1.4);
    });

    test('caption e badge acompanham a escala', () {
      expect(WsTextStyles.caption.fontSize, 13.5);
      expect(WsTextStyles.caption.height, isNull);

      expect(WsTextStyles.badge.fontSize, 12.5);
      expect(WsTextStyles.badge.fontWeight, FontWeight.w600);
      expect(WsTextStyles.badge.height, 1.2);
    });

    test('button e estilos legados permanecem intactos', () {
      expect(WsTextStyles.button.fontSize, 14);
      expect(WsTextStyles.button.fontWeight, FontWeight.bold);
      expect(WsTextStyles.button.height, isNull);

      expect(WsTextStyles.h1.fontSize, 24);
      expect(WsTextStyles.body1.fontSize, 16);
      expect(WsTextStyles.overline.fontSize, 10);
    });
  });
}
