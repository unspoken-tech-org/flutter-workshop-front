import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

import '../support/baseline_capture.dart';
import 'scenarios/customer_scenarios.dart';
import 'scenarios/modal_scenarios.dart';
import 'scenarios/os_scenarios.dart';
import 'scenarios/settings_and_system_scenarios.dart';
import 'touch_targets.dart';
import 'visual_harness.dart';

/// Portão de toque do celular (WORKS-140): em 390px nenhum controle de
/// nenhuma tela fica abaixo de 44×44, nem há overflow.
void main() {
  final scenarios = {
    ...buildCustomerAndHomeScenarios(),
    ...buildOsScenarios(),
    ...buildSettingsAndSystemScenarios(),
    ...buildModalScenarios(),
  };

  // Sem as fontes do app, o texto quadriculado estoura e corta os controles.
  setUpAll(loadDesignSystemFonts);

  for (final MapEntry(key: name, value: scenario) in scenarios.entries) {
    testWidgets('alvos de toque >= 44x44: $name', (tester) async {
      final size = viewportPresets['mobile']!;
      configureBaselineViewport(tester, size: size);
      await pumpVisualScenario(tester, scenario, boundaryKey: GlobalKey());
      // Sempre a página inteira: um controle cortado pela borda da rolagem
      // não tem a medida real.
      await expandViewportToFullPage(tester, size);

      final small = findSmallTouchTargets(tester);
      expect(small, isEmpty);

      // Timers de auto-dismiss (SnackBarUtil) antes do teardown.
      if (scenario.useSnackBarKey) {
        await tester.pump(const Duration(seconds: 4));
      }
    });
  }
}
