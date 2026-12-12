@Tags(['visual'])
library;

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';

import '../support/baseline_capture.dart';
import 'scenarios/catalog_scenarios.dart';
import 'scenarios/customer_scenarios.dart';
import 'scenarios/modal_scenarios.dart';
import 'scenarios/os_scenarios.dart';
import 'scenarios/settings_and_system_scenarios.dart';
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

/// Expande a altura do viewport para capturar o conteúdo vertical completo de
/// telas com scroll (`SingleChildScrollView`, `ListView`, `CustomScrollView`),
/// preservando a largura do preset (breakpoints responsivos) e respeitando um
/// teto de segurança [maxHeight].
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

void main() {
  final scenarios = _buildAllScenarios();
  final requestedViewports = _parseViewports();

  group(
    'visual capture harness',
    () {
      setUpAll(() async {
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

            // Permite capturar telas existentes que tenham RenderFlex overflow
            // (ex.: telas legadas em mobile) registrando o aviso no log sem
            // abortar a geração do PNG; demais erros continuam falhando o teste.
            final previousOnError = FlutterError.onError;
            FlutterError.onError = (details) {
              final msg = details.exceptionAsString();
              if (msg.contains('A RenderFlex overflowed')) {
                debugPrint('⚠ [VISUAL OVERFLOW] $scenarioName [$vpName]: $msg');
                return;
              }
              previousOnError?.call(details);
            };
            addTearDown(() => FlutterError.onError = previousOnError);

            // Renderiza sombras reais (em vez das bordas pretas sólidas que o
            // flutter_test desenha quando debugDisableShadows == true).
            // Restaurado em `finally` (antes de `_verifyInvariants`).
            final previousDisableShadows = debugDisableShadows;
            debugDisableShadows = false;
            try {
              final Widget root = scenario.fullApp
                  ? scenario.builder()
                  : MaterialApp(
                      debugShowCheckedModeBanner: false,
                      navigatorKey: scenario.useSnackBarKey
                          ? SnackBarUtil().navigatorKey
                          : null,
                      scaffoldMessengerKey: scenario.useSnackBarKey
                          ? SnackBarUtil().scaffoldKey
                          : null,
                      theme: withTestRoboto(
                        WsTheme.light(disablePageTransitions: true),
                      ),
                      home: scenario.builder(),
                    );

              await tester.pumpWidget(
                RepaintBoundary(key: boundaryKey, child: root),
              );

              await pumpFrames(tester);
              if (scenario.afterPump != null) {
                await scenario.afterPump!(tester);
              }
              if (_fullPage) {
                await _expandViewportToFullPage(tester, size);
              }

              final outPath = '$_outDir/${scenarioName}_$vpName.png';
              await captureBaselinePng(tester, boundaryKey, outPath);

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
