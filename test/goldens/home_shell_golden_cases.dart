import '../visual/scenarios/customer_scenarios.dart';
import '../visual/scenarios/settings_and_system_scenarios.dart';
import '../visual/visual_harness.dart';
import 'full_page_golden_cases.dart';

void registerHomeShellGoldenTests() {
  final scenarios = <String, VisualScenario>{
    ...buildCustomerAndHomeScenarios(),
    ...buildSettingsAndSystemScenarios(),
  };

  registerFullPageGoldenTests(
    scenarios: scenarios,
    goldenCases: const [
      ('home', 'home.png'),
      ('home__empty', 'home__empty.png'),
      ('drawer_open', 'drawer_open.png'),
    ],
  );
}
