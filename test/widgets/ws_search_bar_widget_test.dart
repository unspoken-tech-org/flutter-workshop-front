import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/widgets/ws_search_bar_widget.dart';

import '../support/widget_test_harness.dart';

const _id = 'test.search';

Future<void> _pump(
  WidgetTester tester, {
  ValueChanged<String>? onChanged,
  VoidCallback? onClear,
  String? badgeLabel,
  ValueChanged<bool>? onFocusChanged,
}) async {
  configureDesktopTestViewport(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: WsTheme.light(),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 480,
            child: WsSearchBarWidget(
              labelText: 'Buscar clientes',
              semanticsIdentifier: _id,
              onChanged: onChanged,
              onClear: onClear,
              onFocusChanged: onFocusChanged,
              badgeLabel: badgeLabel,
            ),
          ),
        ),
      ),
    ),
  );
}

Finder get _editable => find
    .descendant(
      of: find.bySemanticsIdentifier(_id),
      matching: find.byType(EditableText),
    )
    .first;

void main() {
  testWidgets('mostra a dica e acha o campo pelo identificador', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Buscar clientes'), findsOneWidget);
    expect(_editable, findsOneWidget);
    expect(find.bySemanticsIdentifier('$_id.clear'), findsNothing);
  });

  testWidgets('onChanged só dispara depois do debounce', (tester) async {
    final values = <String>[];
    await _pump(tester, onChanged: values.add);

    await tester.enterText(_editable, 'ana');
    await tester.pump(const Duration(milliseconds: 200));
    expect(values, isEmpty);

    await tester.pump(const Duration(milliseconds: 150));
    expect(values, ['ana']);
  });

  testWidgets('limpar zera o texto, cancela o debounce e chama onClear', (
    tester,
  ) async {
    final values = <String>[];
    var clears = 0;
    await _pump(tester, onChanged: values.add, onClear: () => clears++);

    await tester.enterText(_editable, 'jo');
    await tester.pump();
    await tester.tap(find.bySemanticsIdentifier('$_id.clear'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(clears, 1);
    expect(values, isEmpty);
    expect(tester.widget<EditableText>(_editable).controller.text, isEmpty);
    expect(find.bySemanticsIdentifier('$_id.clear'), findsNothing);
  });

  testWidgets('exibe o badge inline quando informado', (tester) async {
    await _pump(tester, badgeLabel: 'Ativos');

    expect(find.text('Ativos'), findsOneWidget);
  });

  testWidgets('avisa onFocusChanged ao ganhar e ao perder o foco', (
    tester,
  ) async {
    final focusChanges = <bool>[];
    await _pump(tester, onFocusChanged: focusChanges.add);

    await tester.tap(_editable);
    await tester.pump();
    expect(focusChanges, [true]);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(focusChanges, [true, false]);
  });
}
