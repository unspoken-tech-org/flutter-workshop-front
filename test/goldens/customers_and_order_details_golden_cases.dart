import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/service_order_details_page.dart';
import 'package:go_router/go_router.dart';

import '../visual/scenarios/customer_scenarios.dart';
import '../visual/scenarios/os_scenarios.dart';
import '../visual/visual_harness.dart';
import 'full_page_golden_cases.dart';

/// Telas aprovadas da Fase 3: Clientes (WORKS-130), Detalhes da OS
/// (WORKS-127) e Lista de OS (WORKS-126). A OS encerrada fica de fora porque
/// depende de `DateTime.now()`.
void registerCustomersAndOrderDetailsGoldenTests() {
  final osScenarios = buildOsScenarios();
  final scenarios = <String, VisualScenario>{
    ...buildCustomerAndHomeScenarios(),
    'os_list': osScenarios['os_list']!,
    // O golden de Detalhes da OS inclui o contato com falha no envio.
    for (final (name, source) in const [
      ('os_details', 'os_details__notificacao_falha'),
      (
        'os_details__tab_historico_expandido',
        'os_details__tab_historico_expandido',
      ),
    ])
      name: _routed(
        osScenarios[source]!,
        name: ServiceOrderDetailsPage.route,
        openedFromList: true,
      ),
  };

  registerFullPageGoldenTests(
    scenarios: scenarios,
    goldenCases: const [
      ('customers_list', 'customers_list.png'),
      ('customers_list__empty', 'customers_list__empty.png'),
      ('customers_list__error', 'customers_list__error.png'),
      ('customer_register', 'customer_register.png'),
      ('os_list', 'os_list.png'),
      ('os_details', 'os_details.png'),
      (
        'os_details__tab_historico_expandido',
        'os_details__tab_historico_expandido.png',
      ),
    ],
  );
}

/// Monta o cenário sob a rota real: sem ela, o shell não marca o item ativo
/// do menu. Com [openedFromList], a tela fica sobre a lista, como no uso
/// normal, e o shell mostra a faixa "Voltar / Ordens de Serviço".
VisualScenario _routed(
  VisualScenario scenario, {
  required String name,
  bool openedFromList = false,
}) {
  final page = GoRoute(
    path: openedFromList ? 'current' : '/',
    name: name,
    builder: (_, _) => scenario.builder(),
  );

  return VisualScenario(
    fullApp: true,
    afterPump: scenario.afterPump,
    builder: () => MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: WsTheme.light(disablePageTransitions: true),
      routerConfig: GoRouter(
        initialLocation: openedFromList ? '/current' : '/',
        routes: [
          if (openedFromList)
            GoRoute(
              path: '/',
              builder: (_, _) => const SizedBox.shrink(),
              routes: [page],
            )
          else
            page,
        ],
      ),
    ),
  );
}
