import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';

import '../../support/widget_test_harness.dart';

const _mobile = Size(390, 844);
const _desktop = Size(1280, 900);

Future<void> _pumpTarget(
  WidgetTester tester, {
  required Size size,
  required VoidCallback onTap,
}) => pumpAppWidget(
  tester,
  Scaffold(
    body: Center(
      child: Semantics(
        identifier: 'alvo',
        button: true,
        child: WsTouchTarget(
          child: InkWell(
            onTap: onTap,
            child: const SizedBox(key: Key('desenho'), width: 20, height: 20),
          ),
        ),
      ),
    ),
  ),
  surfaceSize: size,
);

void main() {
  testWidgets('no celular reserva 44×44 sem mudar o desenho', (tester) async {
    await _pumpTarget(tester, size: _mobile, onTap: () {});

    expect(
      tester.getSemantics(find.bySemanticsIdentifier('alvo')).rect.size,
      const Size(44, 44),
    );
    expect(
      tester.getSize(find.byKey(const Key('desenho'))),
      const Size(20, 20),
    );
    expect(
      tester.getCenter(find.byKey(const Key('desenho'))),
      tester.getCenter(find.byType(WsTouchTarget)),
    );
  });

  testWidgets('toque na margem reservada aciona o controle', (tester) async {
    var taps = 0;
    await _pumpTarget(tester, size: _mobile, onTap: () => taps++);

    final area = tester.getRect(find.byType(WsTouchTarget));
    await tester.tapAt(area.topLeft + const Offset(2, 2));
    await tester.tapAt(area.bottomRight - const Offset(2, 2));
    expect(taps, 2);

    await tester.tapAt(area.topLeft - const Offset(4, 4));
    expect(taps, 2);
  });

  testWidgets('no desktop o controle mantém o tamanho', (tester) async {
    await _pumpTarget(tester, size: _desktop, onTap: () {});

    expect(tester.getSize(find.byType(WsTouchTarget)), const Size(20, 20));
  });

  for (final (size, height) in const [(_mobile, 48.0), (_desktop, 32.0)]) {
    testWidgets('touchSafe em ${size.width.round()}px: $height de altura', (
      tester,
    ) async {
      await pumpAppWidget(
        tester,
        Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => TextButton(
                onPressed: () {},
                style: TextButton.styleFrom(
                  minimumSize: const Size(60, 32),
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.standard,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ).touchSafe(context),
                child: const Text('ok'),
              ),
            ),
          ),
        ),
        surfaceSize: size,
      );

      expect(tester.getSize(find.byType(TextButton)).height, height);
    });
  }
}
