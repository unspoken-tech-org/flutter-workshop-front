import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';

import '../support/golden_harness.dart';
import '../visual/visual_harness.dart';

/// Em página inteira, os 0,5% padrão (~6.700 px) deixariam um badge sumir sem
/// falhar o teste; 0,05% ainda absorve variações de antialias.
const _fullPageMaxDiffPercent = 0.0005;

/// Registra goldens de página inteira (1280 × altura da página) para os
/// cenários informados, aplicando o comparador com tolerância apertada.
void registerFullPageGoldenTests({
  required Map<String, VisualScenario> scenarios,
  required List<(String scenario, String file)> goldenCases,
  Size baseSize = const Size(1280, 900),
}) {
  setUpAll(loadGoldenFonts);

  for (final (scenarioName, file) in goldenCases) {
    testWidgets('golden $scenarioName', (tester) async {
      final scenario = scenarios[scenarioName];
      if (scenario == null) {
        throw StateError('Cenário visual desconhecido: $scenarioName');
      }

      final previousComparator = goldenFileComparator;
      goldenFileComparator = installGoldenComparator(
        maxDiffPercent: _fullPageMaxDiffPercent,
      );
      addTearDown(() => goldenFileComparator = previousComparator);

      final previousDisableShadows = debugDisableShadows;
      debugDisableShadows = false;
      try {
        final boundaryKey = GlobalKey();
        tester.view.physicalSize = baseSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final Widget root = scenario.fullApp
            ? scenario.builder()
            : MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: WsTheme.light(disablePageTransitions: true),
                home: scenario.builder(),
              );

        // Isola o cache de imagens de testes anteriores no mesmo bundle (ex.:
        // NotFoundPage carregando not_found.png antes deste golden).
        imageCache.clear();

        await tester.pumpWidget(RepaintBoundary(key: boundaryKey, child: root));
        await precacheVisualAssets(tester);
        await pumpFrames(tester);
        if (scenario.afterPump != null) {
          await scenario.afterPump!(tester);
        }
        await expandViewportToFullPage(tester, baseSize);

        await expectLater(find.byKey(boundaryKey), matchesGoldenFile(file));
      } finally {
        debugDisableShadows = previousDisableShadows;
      }
    });
  }
}
