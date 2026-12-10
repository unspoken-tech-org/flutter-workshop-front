import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_sort_pills.dart';

import '../../support/widget_test_harness.dart';

enum _Field { name, id }

const _options = [
  WsSortPillOption(
    value: _Field.name,
    label: 'Nome',
    semanticsIdentifier: 'test.sort.name',
  ),
  WsSortPillOption(
    value: _Field.id,
    label: 'ID',
    semanticsIdentifier: 'test.sort.id',
  ),
];

Future<void> _pump(
  WidgetTester tester, {
  required _Field selected,
  required bool ascending,
  ValueChanged<_Field>? onSelect,
  bool compact = false,
}) async {
  configureDesktopTestViewport(tester);
  await tester.pumpWidget(
    MaterialApp(
      theme: WsTheme.light(),
      home: Scaffold(
        body: Center(
          child: WsSortPills<_Field>(
            options: _options,
            selectedValue: selected,
            ascending: ascending,
            onSelect: onSelect ?? (_) {},
            compact: compact,
          ),
        ),
      ),
    ),
  );
}

Material _pillMaterial(WidgetTester tester, String identifier) =>
    tester.widget<Material>(
      find
          .descendant(
            of: find.bySemanticsIdentifier(identifier),
            matching: find.byType(Material),
          )
          .first,
    );

void main() {
  testWidgets('marca só a pílula selecionada, com a direção', (tester) async {
    await _pump(tester, selected: _Field.name, ascending: true);

    expect(find.text('Ordenar:'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
    expect(find.byIcon(Icons.arrow_downward), findsNothing);
    expect(_pillMaterial(tester, 'test.sort.name').color, WsColors.primaryTint);
    expect(_pillMaterial(tester, 'test.sort.id').color, WsColors.surface);
  });

  testWidgets('descendente mostra seta para baixo', (tester) async {
    await _pump(tester, selected: _Field.id, ascending: false);

    expect(find.byIcon(Icons.arrow_downward), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward), findsNothing);
  });

  testWidgets('tocar uma pílula chama onSelect com o valor', (tester) async {
    final selected = <_Field>[];
    await _pump(
      tester,
      selected: _Field.name,
      ascending: true,
      onSelect: selected.add,
    );

    await tester.tap(find.bySemanticsIdentifier('test.sort.id'));
    await tester.tap(find.bySemanticsIdentifier('test.sort.name'));

    expect(selected, [_Field.id, _Field.name]);
  });

  testWidgets(
    'compact esconde o prefixo "Ordenar:" e mantém as pílulas em uma linha',
    (tester) async {
      await _pump(
        tester,
        selected: _Field.name,
        ascending: true,
        compact: true,
      );

      expect(find.text('Ordenar:'), findsNothing);
      expect(find.bySemanticsIdentifier('test.sort.name'), findsOneWidget);
      expect(
        tester.getTopLeft(find.bySemanticsIdentifier('test.sort.name')).dy,
        tester.getTopLeft(find.bySemanticsIdentifier('test.sort.id')).dy,
      );
      expect(find.byIcon(Icons.arrow_upward), findsOneWidget);
    },
  );
}
