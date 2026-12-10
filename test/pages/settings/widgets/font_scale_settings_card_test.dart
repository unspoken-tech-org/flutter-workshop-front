import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/pages/settings/widgets/font_scale_settings_card.dart';

import '../../../support/in_memory_secure_key_value_store.dart';
import '../../../support/widget_test_harness.dart';

void main() {
  Widget buildCard(FontScaleController controller, {double parentScaler = 1}) {
    return MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(parentScaler)),
        child: child ?? const SizedBox.shrink(),
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: FontScaleSettingsCard(controller: controller),
        ),
      ),
    );
  }

  FontScaleController buildController() {
    final controller = FontScaleController(InMemorySecureKeyValueStore());
    addTearDown(controller.dispose);
    return controller;
  }

  Rect optionRect(WidgetTester tester, WsFontScale preset) => tester.getRect(
    find.bySemanticsIdentifier('settings.fontScale.option.${preset.key}'),
  );

  testWidgets(
    'renderiza em desktop e mobile sem overflow em todas as escalas',
    (tester) async {
      const sizes = [Size(1280, 1200), Size(390, 1200)];

      for (final size in sizes) {
        for (final preset in WsFontScale.values) {
          final controller = buildController();
          await controller.setPreset(preset);

          configureDesktopTestViewport(tester, size: size);
          await tester.pumpWidget(buildCard(controller));
          await tester.pump();

          expect(
            tester.takeException(),
            isNull,
            reason: 'estourou em $size com ${preset.key}',
          );
          expect(
            find.bySemanticsIdentifier('settings.fontScale.card'),
            findsOneWidget,
          );
        }
      }
    },
  );

  testWidgets('expõe card, opções e reset com os identificadores do contrato', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final controller = buildController();

    configureDesktopTestViewport(tester, size: const Size(1280, 1200));
    await tester.pumpWidget(buildCard(controller));
    await tester.pump();

    expect(
      find.bySemanticsIdentifier('settings.fontScale.card'),
      findsOneWidget,
    );
    for (final preset in WsFontScale.values) {
      expect(
        find.bySemanticsIdentifier('settings.fontScale.option.${preset.key}'),
        findsOneWidget,
      );
    }
    expect(
      find.bySemanticsIdentifier('settings.fontScale.reset'),
      findsNothing,
    );

    final standard = tester.getSemantics(
      find.bySemanticsIdentifier('settings.fontScale.option.standard'),
    );
    expect(standard.flagsCollection.isButton, isTrue);
    expect(standard.flagsCollection.isSelected, Tristate.isTrue);

    final large = tester.getSemantics(
      find.bySemanticsIdentifier('settings.fontScale.option.large'),
    );
    expect(large.flagsCollection.isSelected, Tristate.isFalse);

    handle.dispose();
  });

  testWidgets('escolher um preset aplica, persiste e destrava o restaurar', (
    tester,
  ) async {
    final store = InMemorySecureKeyValueStore();
    final controller = FontScaleController(store);
    addTearDown(controller.dispose);

    configureDesktopTestViewport(tester, size: const Size(1280, 1200));
    await tester.pumpWidget(buildCard(controller));
    await tester.pump();

    await tester.tap(
      find.bySemanticsIdentifier('settings.fontScale.option.large'),
    );
    await tester.pumpAndSettle();

    expect(controller.current, WsFontScale.large);
    expect(store.values[FontScaleController.storageKey], 'large');
    expect(
      find.bySemanticsIdentifier('settings.fontScale.reset'),
      findsOneWidget,
    );
    expect(
      tester
          .getSemantics(
            find.bySemanticsIdentifier('settings.fontScale.option.large'),
          )
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );

    await tester.tap(find.bySemanticsIdentifier('settings.fontScale.reset'));
    await tester.pumpAndSettle();

    expect(controller.isDefault, isTrue);
    expect(store.values[FontScaleController.storageKey], 'standard');
    expect(
      find.bySemanticsIdentifier('settings.fontScale.reset'),
      findsNothing,
    );
  });

  testWidgets('grade é 4×1 no desktop e 2×2 no mobile', (tester) async {
    final controller = buildController();

    configureDesktopTestViewport(tester, size: const Size(1280, 1200));
    await tester.pumpWidget(buildCard(controller));
    await tester.pump();

    final desktopCompact = optionRect(tester, WsFontScale.compact);
    for (final preset in WsFontScale.values) {
      expect(optionRect(tester, preset).top, desktopCompact.top);
    }
    expect(
      optionRect(tester, WsFontScale.extraLarge).left,
      greaterThan(optionRect(tester, WsFontScale.large).left),
    );

    configureDesktopTestViewport(tester, size: const Size(390, 1200));
    await tester.pumpWidget(buildCard(controller));
    await tester.pump();

    final mobileCompact = optionRect(tester, WsFontScale.compact);
    final mobileStandard = optionRect(tester, WsFontScale.standard);
    final mobileLarge = optionRect(tester, WsFontScale.large);
    final mobileExtraLarge = optionRect(tester, WsFontScale.extraLarge);

    expect(mobileStandard.top, mobileCompact.top);
    expect(mobileLarge.left, mobileCompact.left);
    expect(mobileExtraLarge.left, greaterThan(mobileLarge.left));
    expect(mobileLarge.top, greaterThan(mobileCompact.top));
    expect(mobileExtraLarge.top, mobileLarge.top);
  });

  testWidgets('explica que a escolha vale neste aparelho, não no computador', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1280, 1200));
    await tester.pumpWidget(buildCard(buildController()));
    await tester.pump();

    expect(find.textContaining('neste aparelho'), findsOneWidget);
    expect(find.textContaining('neste computador'), findsNothing);
  });

  testWidgets('prévia escala pelo preset mesmo sob outro textScaler', (
    tester,
  ) async {
    final controller = buildController();
    await controller.setPreset(WsFontScale.compact);

    configureDesktopTestViewport(tester, size: const Size(1280, 1200));
    await tester.pumpWidget(buildCard(controller, parentScaler: 1.6));
    await tester.pump();

    final previewMediaQueries = tester
        .widgetList<MediaQuery>(
          find.descendant(
            of: find.byType(FontScaleSettingsCard),
            matching: find.byType(MediaQuery),
          ),
        )
        .toList();
    expect(previewMediaQueries, isNotEmpty);
    expect(
      previewMediaQueries.first.data.textScaler,
      const TextScaler.linear(0.90),
    );
    expect(find.text('#1042'), findsOneWidget);
    expect(find.text('Em bancada'), findsOneWidget);
    expect(find.text('Maria Silva · Lava e Seca LG 11kg'), findsOneWidget);
    expect(find.text('Não centrifuga · R\$ 380,00'), findsOneWidget);
  });
}
