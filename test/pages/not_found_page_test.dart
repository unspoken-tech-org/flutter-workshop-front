import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/pages/not_found_page.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:provider/provider.dart';

void main() {
  group('NotFoundPage', () {
    testWidgets('exibe conteudo padrao sem overflow em 1280 e 390', (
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
          ChangeNotifierProvider(
            create: (_) => WsDrawerController(),
            child: MaterialApp(
              theme: WsTheme.light(),
              home: const NotFoundPage(),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Página não encontrada'), findsOneWidget);
        expect(
          find.text('O conteúdo que você está procurando não existe.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    });
  });
}
