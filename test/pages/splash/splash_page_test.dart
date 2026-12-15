import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/pages/splash/splash_page.dart';

void main() {
  group('SplashPage', () {
    testWidgets('exibe restauracao de sessao sem overflow em 1280 e 390', (
      tester,
    ) async {
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      for (final size in const [Size(1280, 900), Size(390, 844)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(theme: WsTheme.light(), home: const SplashPage()),
        );
        await tester.pump();

        expect(find.byType(SplashPage), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Restaurando sessão...'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
