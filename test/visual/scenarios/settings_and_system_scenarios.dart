import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/pages/bootstrap_error/bootstrap_error_page.dart';
import 'package:flutter_workshop_front/pages/config_error/config_error_app.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/pages/not_found_page.dart';
import 'package:flutter_workshop_front/pages/settings/settings_page.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_workshop_front/pages/setup/setup_page.dart';
import 'package:flutter_workshop_front/pages/splash/splash_page.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../support/fakes/fake_auth_service.dart';
import '../../support/fakes/fake_notification_template_repository.dart';
import '../../support/fakes/fake_service_order_repositories.dart';
import '../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../support/fixtures/notification_template_fixture.dart';
import '../../support/fixtures/service_order_fixture.dart';
import '../../support/fixtures/whatsapp_session_fixture.dart';
import '../visual_fixtures.dart';
import '../visual_harness.dart';

Map<String, VisualScenario> buildSettingsAndSystemScenarios() => {
  'settings__conectado': VisualScenario(
    builder: () => _buildSettings(connected: true),
  ),
  'settings__desconectado': VisualScenario(
    builder: () => _buildSettings(connected: false),
  ),
  'drawer_open': VisualScenario(
    builder: _buildDrawerHome,
    fullApp: true,
    afterPump: (tester) async {
      final menuBtn = find.byIcon(Symbols.menu);
      if (menuBtn.evaluate().isNotEmpty) {
        await tester.tap(menuBtn.first);
        await pumpFrames(tester);
      }
    },
  ),
  'setup': const VisualScenario(builder: _buildSetup),
  'setup__empty': const VisualScenario(
    builder: _buildSetup,
    afterPump: _tapSetupSubmit,
  ),
  'setup__error': const VisualScenario(
    builder: _buildSetupFailure,
    afterPump: _submitSetupFakeKey,
  ),
  'setup__connecting': const VisualScenario(
    builder: _buildSetupConnecting,
    afterPump: _submitSetupFakeKey,
  ),
  'splash': const VisualScenario(builder: _buildSplash),
  'bootstrap_error__offline': VisualScenario(
    builder: () => _buildBootstrapError(AuthRouteState.offline),
  ),
  'bootstrap_error__storage': VisualScenario(
    builder: () => _buildBootstrapError(AuthRouteState.storageError),
  ),
  'not_found': VisualScenario(
    builder: _buildNotFound,
    afterPump: (tester) async {
      await precacheImage(
        const AssetImage('assets/images/not_found.png'),
        tester.element(find.byType(NotFoundPage)),
      );
      await pumpFrames(tester);
    },
  ),
  'config_error': const VisualScenario(
    builder: _buildConfigError,
    fullApp: true,
  ),
};

Widget _buildSettings({required bool connected}) {
  PackageInfo.setMockInitialValues(
    appName: 'Workshop',
    packageName: 'br.com.workshop',
    version: '2.5.0',
    buildNumber: '1',
    buildSignature: '',
  );
  final whatsAppRepo = FakeWhatsAppSessionRepository(
    statusResult: Ok(
      buildWhatsAppSession(
        connected: connected,
        status: connected
            ? WhatsAppSession.statusWorking
            : WhatsAppSession.statusStopped,
        phone: connected ? '5511999990000' : null,
      ),
    ),
  );
  final templateRepo = FakeNotificationTemplateRepository(
    listResult: Ok(buildNotificationTemplates()),
  );

  return wrapWithProviders(
    whatsAppSessionRepository: whatsAppRepo,
    notificationTemplateRepository: templateRepo,
    child: const _SettingsRouteHost(child: SettingsPage()),
  );
}

/// Na captura mobile direta, monta a rota nomeada de Configurações para o
/// shell exibir o título e o voltar; dentro de um GoRouter existente (goldens
/// desktop), mantém exatamente o filho.
class _SettingsRouteHost extends StatelessWidget {
  const _SettingsRouteHost({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (GoRouter.maybeOf(context) != null) return child;
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: WsTheme.light(disablePageTransitions: true),
      routerConfig: GoRouter(
        initialLocation: '/current',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const SizedBox.shrink(),
            routes: [
              GoRoute(
                path: 'current',
                name: SettingsPage.route,
                builder: (_, _) => child,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Widget _buildDrawerHome() {
  final orderRepo = FakeServiceOrderRepository();
  orderRepo.onGetStatistics = () async => Ok(makeStitchHomeStatistics());
  orderRepo.onList = (query) async {
    if (query.urgency == true && query.revision == true) {
      return Ok(buildPage(const [], size: 1, totalElements: 0, last: true));
    }
    final orders = makeStitchHomeOrders();
    return Ok(
      buildPage(orders, size: 10, totalElements: orders.length, last: true),
    );
  };
  final deviceRepo = FakeCustomerDeviceRepository();
  deviceRepo.onFindDuplicateCandidates = (_, _) async =>
      Ok(buildPage(const [], size: 1, totalElements: 0, last: true));

  return wrapWithProviders(
    serviceOrderRepository: orderRepo,
    customerDeviceRepository: deviceRepo,
    drawerController: WsDrawerController(),
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: WsTheme.light(disablePageTransitions: true),
      routerConfig: GoRouter(
        initialLocation: HomePage.route,
        routes: [
          GoRoute(
            path: HomePage.route,
            name: HomePage.route,
            builder: (_, _) => const HomePage(),
          ),
        ],
      ),
    ),
  );
}

const _fakeSetupApiKey = 'chave-de-api-ficticia';

Widget _buildSetup() => _buildSetupWithAuth(FakeAuthService());

Widget _buildSetupWithAuth(FakeAuthService authService) => wrapWithProviders(
  authService: authService,
  authNotifier: AuthNotifier(initialState: AuthRouteState.needsSetup),
  child: const SetupPage(),
);

Widget _buildSetupFailure() => _buildSetupWithAuth(
  FakeAuthService(
    onAuthenticate: (_) async => throw Exception('authentication failed'),
  ),
);

Widget _buildSetupConnecting() => _buildSetupWithAuth(
  FakeAuthService(onAuthenticate: (_) => Completer<void>().future),
);

Future<void> _tapSetupSubmit(WidgetTester tester) async {
  await tester.tap(find.bySemanticsIdentifier('setup.submit'));
  await pumpFrames(tester);
}

Future<void> _submitSetupFakeKey(WidgetTester tester) async {
  await tester.enterText(
    find.bySemanticsIdentifier('setup.apiKey'),
    _fakeSetupApiKey,
  );
  await tester.pump();
  await _tapSetupSubmit(tester);
}

Widget _buildSplash() => const SplashPage();

Widget _buildBootstrapError(AuthRouteState state) => wrapWithProviders(
  authNotifier: AuthNotifier(initialState: state),
  child: const BootstrapErrorPage(),
);

Widget _buildNotFound() => wrapWithProviders(child: const NotFoundPage());

Widget _buildConfigError() => const ConfigErrorApp(
  message:
      'Variável API_BASE_URL ausente ou inválida. Verifique a configuração de build antes de iniciar o aplicativo.',
);
