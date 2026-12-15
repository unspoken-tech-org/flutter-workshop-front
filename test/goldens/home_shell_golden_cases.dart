import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden_harness.dart';
import '../visual/scenarios/customer_scenarios.dart';
import '../visual/scenarios/settings_and_system_scenarios.dart';
import '../visual/visual_harness.dart';

Future<void> _loadMaterialIconsFont() async {
  final candidates = <String>[];
  final envRoot = Platform.environment['FLUTTER_ROOT'];
  if (envRoot != null && envRoot.isNotEmpty) {
    candidates.add(
      '$envRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  }
  for (final dir in (Platform.environment['PATH'] ?? '').split(':')) {
    if (dir.isEmpty) continue;
    final flutterBin = File('$dir/flutter');
    if (!flutterBin.existsSync()) continue;
    try {
      final resolved = flutterBin.resolveSymbolicLinksSync();
      final root = Directory(resolved).parent.parent.path;
      candidates.add(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      );
    } catch (_) {
      // Ignora entradas inválidas do PATH.
    }
  }
  for (final path in candidates) {
    final file = File(path);
    if (!file.existsSync()) continue;
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
    await loader.load();
    return;
  }
}

/// Expande o viewport para a altura total da página, preservando a largura
/// desktop de 1280px (mesmo comportamento de `scripts/capture-screen.sh`).
Future<void> _expandViewportToFullPage(
  WidgetTester tester,
  Size baseSize, {
  double maxHeight = 4800,
}) async {
  final dpr = tester.view.devicePixelRatio;
  var currentHeight = baseSize.height;

  // Até 2 passadas para acomodar listas lazy que recalculam maxScrollExtent.
  for (var pass = 0; pass < 2; pass++) {
    double maxOverflow = 0;
    for (final element in find.byType(Scrollable).evaluate()) {
      final state = (element as StatefulElement).state;
      if (state is! ScrollableState) continue;
      final position = state.position;
      if (position.axis != Axis.vertical) continue;
      if (!position.hasContentDimensions) continue;
      final extent = position.maxScrollExtent;
      if (extent.isFinite && extent > maxOverflow) {
        maxOverflow = extent;
      }
    }

    if (maxOverflow <= 1.0) break;

    final targetHeight = (currentHeight + maxOverflow + 16).clamp(
      baseSize.height,
      maxHeight,
    );
    if (targetHeight <= currentHeight + 1.0) break;

    currentHeight = targetHeight;
    tester.view.physicalSize = Size(baseSize.width * dpr, currentHeight * dpr);
    await pumpFrames(tester);
  }
}

void registerHomeShellGoldenTests() {
  setUpAll(() async {
    await loadGoldenFonts();
    await _loadMaterialIconsFont();
  });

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
      goldenFileComparator = installGoldenComparator();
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
        await _expandViewportToFullPage(tester, baseSize);

        await expectLater(find.byKey(boundaryKey), matchesGoldenFile(file));
      } finally {
        debugDisableShadows = previousDisableShadows;
      }
    });
  }
}
