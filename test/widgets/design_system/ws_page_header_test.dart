import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_page_header.dart';

import '../../support/widget_test_harness.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 1000,
}) async {
  configureDesktopTestViewport(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: WsTheme.light(),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('renderiza título, subtítulo e ação na mesma linha', (
    tester,
  ) async {
    var pressed = 0;
    await _pump(
      tester,
      WsPageHeader(
        title: 'Clientes',
        subtitle: '120 cadastrados',
        action: Semantics(
          identifier: 'test.header.add',
          child: FilledButton(
            onPressed: () => pressed++,
            child: const Text('Adicionar'),
          ),
        ),
      ),
    );

    expect(find.text('Clientes'), findsOneWidget);
    expect(find.text('120 cadastrados'), findsOneWidget);
    final titleY = tester.getCenter(find.text('Clientes')).dy;
    final actionY = tester.getCenter(find.text('Adicionar')).dy;
    expect(actionY, lessThan(titleY + 20));

    await tester.tap(find.bySemanticsIdentifier('test.header.add'));
    expect(pressed, 1);
  });

  testWidgets('em largura compacta a ação vai para baixo do título', (
    tester,
  ) async {
    await _pump(
      tester,
      WsPageHeader(
        title: 'Clientes',
        action: FilledButton(onPressed: () {}, child: const Text('Adicionar')),
      ),
      width: 360,
    );

    final titleBottom = tester.getBottomLeft(find.text('Clientes')).dy;
    final actionTop = tester.getTopLeft(find.byType(FilledButton)).dy;
    expect(actionTop, greaterThan(titleBottom));
  });

  testWidgets('sem subtítulo nem ação renderiza só o título', (tester) async {
    await _pump(tester, const WsPageHeader(title: 'Ordens de Serviço'));

    expect(find.text('Ordens de Serviço'), findsOneWidget);
    expect(find.byType(LayoutBuilder), findsNothing);
  });
}
