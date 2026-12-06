import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/app_route.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/main.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'support/in_memory_secure_key_value_store.dart';

void main() {
  testWidgets('MyApp aplica e troca o textScaler global pelo controller', (
    tester,
  ) async {
    final deps = AppDependencies.create(
      AppConfig.fromValues(
        baseUrl: 'https://api.test',
        isReleaseMode: false,
        isDebugMode: true,
      ),
      InMemorySecureKeyValueStore(),
    );
    addTearDown(deps.fontScaleController.dispose);
    deps.authNotifier.setState(AuthRouteState.authenticated, notify: false);

    TextScaler? capturedScaler;
    FontScaleController? capturedController;
    final router = buildRouter(
      deps.authNotifier,
      routesOverride: [
        GoRoute(
          path: '/home',
          builder: (context, _) {
            capturedScaler = MediaQuery.textScalerOf(context);
            capturedController = context.read<FontScaleController>();
            return const SizedBox.shrink();
          },
        ),
      ],
    );

    await tester.pumpWidget(MyApp(router: router, deps: deps));
    await tester.pump();

    expect(capturedController, same(deps.fontScaleController));
    expect(capturedScaler, const TextScaler.linear(1));

    final saving = deps.fontScaleController.setPreset(WsFontScale.large);
    await tester.pump();
    await saving;

    expect(capturedScaler, const TextScaler.linear(1.12));
  });
}
