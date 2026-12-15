import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';

import '../../support/widget_test_harness.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  configureDesktopTestViewport(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: WsTheme.light(),
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('renderiza flat, com borda e raio padrão', (tester) async {
    await _pump(tester, const WsCard(child: Text('Conteúdo')));

    expect(find.text('Conteúdo'), findsOneWidget);
    final material = tester.widget<Material>(
      find.descendant(of: find.byType(WsCard), matching: find.byType(Material)),
    );
    final shape = material.shape! as RoundedRectangleBorder;
    expect(material.color, WsColors.surface);
    expect(material.elevation, 0);
    expect(shape.side.color, WsColors.border);
    expect(shape.borderRadius, BorderRadius.circular(WsRadius.md));
  });

  testWidgets('card clicável dispara onTap pelo identificador', (tester) async {
    var taps = 0;
    await _pump(
      tester,
      WsCard(
        semanticsIdentifier: 'test.card',
        onTap: () => taps++,
        child: const Text('Clique'),
      ),
    );

    await tester.tap(find.bySemanticsIdentifier('test.card'));
    expect(taps, 1);
    final ink = tester.widget<InkWell>(find.byType(InkWell));
    expect(ink.mouseCursor, SystemMouseCursors.click);
  });

  test('card clicável sem identificador falha no assert', () {
    expect(
      () => WsCard(onTap: () {}, child: const SizedBox()),
      throwsAssertionError,
    );
  });
}
