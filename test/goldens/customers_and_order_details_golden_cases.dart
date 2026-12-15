import '../visual/scenarios/customer_scenarios.dart';
import '../visual/scenarios/os_scenarios.dart';
import '../visual/visual_harness.dart';
import 'full_page_golden_cases.dart';

/// Telas aprovadas da Fase 3: Clientes (WORKS-130) e Detalhes da OS
/// (WORKS-127). A Lista de OS e a OS encerrada ficam de fora: a primeira
/// ainda está em aprovação e a segunda depende de `DateTime.now()`.
void registerCustomersAndOrderDetailsGoldenTests() {
  final scenarios = <String, VisualScenario>{
    ...buildCustomerAndHomeScenarios(),
    ...buildOsScenarios(),
  };

  registerFullPageGoldenTests(
    scenarios: scenarios,
    goldenCases: const [
      ('customers_list', 'customers_list.png'),
      ('customers_list__empty', 'customers_list__empty.png'),
      ('customers_list__error', 'customers_list__error.png'),
      ('customer_register', 'customer_register.png'),
      ('os_details', 'os_details.png'),
      (
        'os_details__tab_historico_expandido',
        'os_details__tab_historico_expandido.png',
      ),
    ],
  );
}
