import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/pages/customer_devices/duplicates/duplicate_merge_page.dart';
import 'package:flutter_workshop_front/pages/customers/customer_detail/customer_detail_page.dart';
import 'package:flutter_workshop_front/pages/service_orders/new_order/new_service_order_page.dart';
import 'package:flutter_workshop_front/pages/settings/settings_page.dart';
import 'package:go_router/go_router.dart';

import '../visual/scenarios/customer_scenarios.dart';
import '../visual/scenarios/os_scenarios.dart';
import '../visual/scenarios/settings_and_system_scenarios.dart';
import '../visual/visual_harness.dart';
import 'full_page_golden_cases.dart';

/// Telas aprovadas da Wave 2 no desktop: ficha do cliente (WORKS-131),
/// Nova OS (WORKS-129), unificação de duplicados (WORKS-132), Configurações
/// (WORKS-133) e telas de sistema (WORKS-134).
void registerWave2DesktopGoldenTests() {
  final customerScenarios = buildCustomerAndHomeScenarios();
  final osScenarios = buildOsScenarios();
  final systemScenarios = buildSettingsAndSystemScenarios();

  final scenarios = <String, VisualScenario>{
    'customer_detail': _routed(
      customerScenarios['customer_detail']!,
      name: CustomerDetailPage.route,
      openedFromList: true,
    ),
    'new_order': _routed(
      osScenarios['new_order__step_cliente']!,
      name: NewServiceOrderPage.route,
      openedFromList: true,
    ),
    'duplicates_merge': _routed(
      customerScenarios['duplicates_merge']!,
      name: DuplicateMergePage.route,
      openedFromList: true,
    ),
    'settings': _routed(
      systemScenarios['settings__conectado']!,
      name: SettingsPage.route,
      openedFromList: true,
    ),
    'setup': systemScenarios['setup']!,
    'bootstrap_error': systemScenarios['bootstrap_error__offline']!,
    'not_found': systemScenarios['not_found']!,
  };

  registerFullPageGoldenTests(
    scenarios: scenarios,
    goldenCases: const [
      ('customer_detail', 'customer_detail.png'),
      ('new_order', 'new_order.png'),
      ('duplicates_merge', 'duplicates_merge.png'),
      ('settings', 'settings.png'),
      ('setup', 'setup.png'),
      ('bootstrap_error', 'bootstrap_error.png'),
      ('not_found', 'not_found.png'),
    ],
  );
}

/// Monta o cenário sob a rota real: sem ela, o shell não marca o item ativo
/// do menu. Com [openedFromList], a tela fica sobre a lista, como no uso
/// normal, e o shell mostra a faixa "Voltar / <pai> › <atual>".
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
