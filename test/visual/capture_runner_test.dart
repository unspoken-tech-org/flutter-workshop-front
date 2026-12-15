@Tags(['visual'])
library;

import 'dart:io';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import '../support/baseline_capture.dart';
import 'scenarios/catalog_scenarios.dart';
import 'scenarios/customer_scenarios.dart';
import 'scenarios/modal_scenarios.dart';
import 'scenarios/os_scenarios.dart';
import 'scenarios/settings_and_system_scenarios.dart';
import 'touch_targets.dart';
import 'visual_harness.dart';

const _flutterRoot = String.fromEnvironment('FLUTTER_ROOT');
const _outDir = String.fromEnvironment('CAPTURE_OUT');
const _scenarioFilter = String.fromEnvironment('CAPTURE_SCENARIO');
const _viewportsRaw = String.fromEnvironment(
  'CAPTURE_VIEWPORTS',
  defaultValue: 'desktop,mobile',
);
const _fullPage = bool.fromEnvironment('CAPTURE_FULL_PAGE', defaultValue: true);

Map<String, VisualScenario> _buildAllScenarios() => {
  ...buildCustomerAndHomeScenarios(),
  ...buildOsScenarios(),
  ...buildSettingsAndSystemScenarios(),
  ...buildModalScenarios(),
  ...buildCatalogScenarios(),
};

List<String> _parseViewports() {
  return _viewportsRaw
      .split(',')
      .map((v) => v.trim())
      .where((v) => v.isNotEmpty)
      .toList();
}

/// Anexa a `tap_<viewport>.txt` os controles abaixo de 44×44 do cenário.
void _recordTouchTargets(
  String viewport,
  String scenarioName,
  WidgetTester tester,
) {
  final file = File('$_outDir/tap_$viewport.txt');
  final small = [
    for (final t in findSmallTouchTargets(tester))
      '  ${t.size.width.round()}x${t.size.height.round()} ${t.label}',
  ];
  file.writeAsStringSync(
    '${['## $scenarioName', ...small].join('\n')}\n',
    mode: FileMode.append,
  );
}

void main() {
  final scenarios = _buildAllScenarios();
  final requestedViewports = _parseViewports();

  group(
    'visual capture harness',
    () {
      setUpAll(() async {
        for (final viewport in requestedViewports) {
          final report = File('$_outDir/tap_$viewport.txt');
          if (report.existsSync()) report.deleteSync();
        }
        await loadRealFlutterFonts(_flutterRoot);
      });

      for (final entry in scenarios.entries) {
        final scenarioName = entry.key;
        if (!matchesScenario(scenarioName, _scenarioFilter)) {
          continue;
        }
        final scenario = entry.value;

        for (final vpName in requestedViewports) {
          final size = viewportPresets[vpName];
          if (size == null) {
            throw ArgumentError(
              'Viewport desconhecido: "$vpName". '
              'Disponíveis: ${viewportPresets.keys.join(', ')}',
            );
          }

          testWidgets('$scenarioName [$vpName]', (tester) async {
            configureBaselineViewport(tester, size: size);
            final boundaryKey = GlobalKey();

            // Renderiza sombras reais (em vez das bordas pretas sólidas que o
            // flutter_test desenha quando debugDisableShadows == true).
            // Restaurado em `finally` (antes de `_verifyInvariants`).
            final previousDisableShadows = debugDisableShadows;
            debugDisableShadows = false;
            try {
              await pumpVisualScenario(
                tester,
                scenario,
                boundaryKey: boundaryKey,
              );
              final isMobile = size.width < 800;
              if (_fullPage && !(isMobile && scenario.mobileViewportOnly)) {
                await expandViewportToFullPage(tester, size);
              }

              final outPath = '$_outDir/${scenarioName}_$vpName.png';
              await captureBaselinePng(tester, boundaryKey, outPath);
              if (isMobile) {
                _recordTouchTargets(vpName, scenarioName, tester);
              }

              // Drena timers de auto-dismiss (ex.: SnackBarUtil) antes do teardown.
              if (scenario.useSnackBarKey) {
                await tester.pump(const Duration(seconds: 4));
              }
            } finally {
              debugDisableShadows = previousDisableShadows;
            }
          });
        }
      }
    },
    skip: _outDir.isEmpty
        ? 'Execução sob demanda via scripts/capture-screen.sh'
        : false,
  );
}
