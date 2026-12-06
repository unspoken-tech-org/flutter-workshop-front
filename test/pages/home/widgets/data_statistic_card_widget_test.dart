import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/home/widgets/data_statistic_card_widget.dart';

import '../../../support/widget_test_harness.dart';

Widget _card({VoidCallback? onPressed}) {
  return Scaffold(
    body: Center(
      child: DataStatisticCardWidget(
        title: 'Aguardando aprovação',
        value: 12,
        iconData: Icons.watch_later_outlined,
        iconColor: WsColors.primary,
        backgroundIconColor: WsColors.primaryTint,
        change: 3,
        onPressed: onPressed ?? () {},
        semanticsIdentifier: 'home.stats.waiting',
      ),
    ),
  );
}

void main() {
  testWidgets('rótulo e rodapé usam os papéis de texto do DS (WORKS-55)', (
    tester,
  ) async {
    await pumpAppWidget(tester, _card(), surfaceSize: const Size(1280, 800));

    expect(find.bySemanticsIdentifier('home.stats.waiting'), findsOneWidget);
    expect(find.text('Aguardando aprovação'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('+3 este mês'), findsOneWidget);

    final title = tester.widget<Text>(find.text('Aguardando aprovação'));
    expect(
      title.style,
      WsTextStyles.fieldLabel.copyWith(color: WsColors.textSecondary),
    );

    final footnote = tester.widget<Text>(find.text('+3 este mês'));
    expect(
      footnote.style,
      WsTextStyles.caption.copyWith(color: WsColors.textSecondary),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('abre a listagem ao tocar no card', (tester) async {
    var tapped = false;
    await pumpAppWidget(
      tester,
      _card(onPressed: () => tapped = true),
      surfaceSize: const Size(1280, 800),
    );

    await tester.tap(find.text('12'));
    await tester.pump();

    expect(tapped, isTrue);
  });

  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    for (final scale in const [1.0, 1.25]) {
      testWidgets('sem overflow em ${size.width.round()}px com escala $scale', (
        tester,
      ) async {
        await pumpAppWidget(
          tester,
          _card(),
          surfaceSize: size,
          textScaler: TextScaler.linear(scale),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aguardando aprovação'), findsOneWidget);
        expect(find.text('+3 este mês'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
