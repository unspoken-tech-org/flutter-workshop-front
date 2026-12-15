import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_status_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/models/home_table/status_enum.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_flag_badge.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_status_badge.dart';
import 'package:material_symbols_icons/symbols.dart';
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
    find
        .descendant(of: find.byType(badge), matching: find.byType(Container))
        .first,
  );
  return container.decoration! as BoxDecoration;
}

void main() {
  testWidgets('WsDeviceCodeBadge usa superfície, borda e mono tabular', (
    tester,
  ) async {
    await _pump(tester, const WsDeviceCodeBadge(code: 'AP-0042'));

    final decoration = _decorationOf(tester, WsDeviceCodeBadge);
    expect(decoration.color, WsColors.surface);
    expect((decoration.border! as Border).top.color, WsColors.border);
    final text = tester.widget<Text>(find.text('AP-0042'));
    expect(text.style!.color, WsColors.textPrimary);
    expect(text.style!.fontFamily, 'JetBrains Mono');
    expect(text.style!.fontWeight, FontWeight.w600);
  });

  testWidgets('WsStatusBadge usa WsStatusColors, pílula e labelMd', (
    tester,
  ) async {
    await _pump(tester, const WsStatusBadge(status: StatusEnum.inProgress));

    expect(find.text('Em andamento'), findsOneWidget);
    final decoration = _decorationOf(tester, WsStatusBadge);
    expect(decoration.color, WsStatusColors.emAndamento.background);
    expect(
      (decoration.borderRadius! as BorderRadius).topLeft,
      const Radius.circular(WsRadius.pill),
    );
    final text = tester.widget<Text>(find.text('Em andamento'));
    expect(text.style!.color, WsStatusColors.emAndamento.foreground);
    expect(text.style!.fontSize, 12);
    expect(text.style!.fontWeight, FontWeight.w600);
  });

  testWidgets('WsStatusBadge corta com reticências em largura apertada', (
    tester,
  ) async {
    await _pump(
      tester,
      const SizedBox(
        width: 60,
        child: Row(
          children: [
            Flexible(child: WsStatusBadge(status: StatusEnum.waitingApproval)),
          ],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('WsFlagBadge compacto usa ícone Symbols e tooltip', (
    tester,
  ) async {
    await _pump(tester, const WsFlagBadge.urgent(compact: true));

    expect(find.byTooltip('Urgente'), findsOneWidget);
    expect(find.byIcon(Symbols.hourglass_top), findsOneWidget);
    final decoration = _decorationOf(tester, WsFlagBadge);
    expect(decoration.color, WsColors.dangerTint);
    expect((decoration.border! as Border).top.color, WsColors.dangerBorder);
    expect(tester.getSize(find.byType(WsFlagBadge)), const Size(24, 24));
  });

  testWidgets('WsFlagBadge com rótulo usa violeta para Revisão', (
    tester,
  ) async {
    await _pump(tester, const WsFlagBadge.revision());

    expect(find.text('Revisão'), findsOneWidget);
    expect(find.byIcon(Symbols.history), findsOneWidget);
    final decoration = _decorationOf(tester, WsFlagBadge);
    expect(decoration.color, WsColors.violetTint);
    expect((decoration.border! as Border).top.color, WsColors.violetBorder);
    final text = tester.widget<Text>(find.text('Revisão'));
    expect(text.style!.color, WsColors.violet);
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
