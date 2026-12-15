import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/config_error/config_error_app.dart';

void main() {
  testWidgets('mostra a mensagem do AppConfigException', (tester) async {
    await tester.pumpWidget(
      const ConfigErrorApp(message: 'BASE_URL deve usar https://'),
    );

    expect(find.text('Configuração do aplicativo inválida'), findsOneWidget);
    expect(find.text('BASE_URL deve usar https://'), findsOneWidget);
    expect(find.byType(SelectableText), findsOneWidget);
    expect(
      find.text('Reinstale o aplicativo ou contate o suporte.'),
      findsOneWidget,
    );
  });

  testWidgets('nao gera overflow em 1280 e 390', (tester) async {
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    for (final size in const [Size(1280, 900), Size(390, 844)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        const ConfigErrorApp(
          message:
              'Variável API_BASE_URL ausente ou inválida. Verifique a configuração de build antes de iniciar o aplicativo.',
        ),
      );
      await tester.pump();

      expect(find.text('Configuração do aplicativo inválida'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
