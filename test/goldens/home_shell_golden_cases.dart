import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden_harness.dart';
import '../visual/scenarios/customer_scenarios.dart';
import '../visual/scenarios/settings_and_system_scenarios.dart';
import '../visual/visual_harness.dart';

/// Em página inteira, os 0,5% padrão (~6.700 px) deixariam um badge sumir sem
/// falhar o teste; 0,05% ainda absorve variações de antialias.
const _fullPageMaxDiffPercent = 0.0005;

void registerHomeShellGoldenTests() {
  setUpAll(loadGoldenFonts);

  final scenarios = <String, VisualScenario>{
    ...buildCustomerAndHomeScenarios(),
    ...buildSettingsAndSystemScenarios(),
  };

  const goldenCases = <(String scenario, String file)>[
    ('home', 'home.png'),
    ('home__empty', 'home__empty.png'),
    ('drawer_open', 'drawer_open.png'),
  ];

  for (final (scenarioName, file) in goldenCases) {
    testWidgets('golden $scenarioName', (tester) async {
      final scenario = scenarios[scenarioName]!;
      final previousComparator = goldenFileComparator;
      goldenFileComparator = installGoldenComparator(
        maxDiffPercent: _fullPageMaxDiffPercent,
      );
      addTearDown(() => goldenFileComparator = previousComparator);

      final previousDisableShadows = debugDisableShadows;
      debugDisableShadows = false;
      try {
        final boundaryKey = GlobalKey();
        const baseSize = Size(1280, 900);
        tester.view.physicalSize = baseSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          RepaintBoundary(key: boundaryKey, child: scenario.builder()),
        );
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
