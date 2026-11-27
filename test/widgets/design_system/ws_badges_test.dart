import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_device_code_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_warranty_badge.dart';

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

BoxDecoration _decorationOf(WidgetTester tester, Type badge) {
  final container = tester.widget<Container>(
    find.descendant(of: find.byType(badge), matching: find.byType(Container)),
  );
  return container.decoration! as BoxDecoration;
}

void main() {
  testWidgets('WsDeviceCodeBadge usa o tint primário e texto w700', (
    tester,
  ) async {
    await _pump(tester, const WsDeviceCodeBadge(code: 'AP-0042'));

    final decoration = _decorationOf(tester, WsDeviceCodeBadge);
    expect(decoration.color, WsColors.primaryTint);
    expect((decoration.border! as Border).top.color, WsColors.primaryBorder);
    final text = tester.widget<Text>(find.text('AP-0042'));
    expect(text.style!.color, WsColors.primaryDark);
    expect(text.style!.fontWeight, FontWeight.w700);
  });

  testWidgets('WsWarrantyBadge mostra rótulo padrão, ícone e tint verde', (
    tester,
  ) async {
    await _pump(tester, const WsWarrantyBadge());

    expect(find.text(WsWarrantyBadge.defaultLabel), findsOneWidget);
    expect(find.byIcon(Icons.verified_user_outlined), findsOneWidget);
    final decoration = _decorationOf(tester, WsWarrantyBadge);
    expect(decoration.color, WsColors.warrantyBg);
    expect((decoration.border! as Border).top.color, WsColors.warrantyBorder);
    final text = tester.widget<Text>(find.text(WsWarrantyBadge.defaultLabel));
    expect(text.style!.color, WsColors.warrantyText);
  });

  testWidgets('WsWarrantyBadge aceita rótulo próprio sem ícone', (
    tester,
  ) async {
    await _pump(
      tester,
      const WsWarrantyBadge(label: 'Garantia até 10/12', showIcon: false),
    );

    expect(find.text('Garantia até 10/12'), findsOneWidget);
    expect(find.byIcon(Icons.verified_user_outlined), findsNothing);
  });
}
