import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_flow.dart';
import 'package:flutter_workshop_front/app_route.dart';
import 'package:flutter_workshop_front/core/agent/agent_toolkit.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/logging/global_error_logging.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/core/security/secure_key_value_store.dart';
import 'package:flutter_workshop_front/pages/config_error/config_error_app.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/notification_template/notification_template_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/services/auth/auth_service.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';

Future<void> main() => runWithAgentToolkit(_startApp);

Future<void> _startApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLogger.init();
  installGlobalErrorLogging();
  unawaited(logAppStart());

  final AppConfig config;
  try {
    config = AppConfig.fromEnvironment();
  } on AppConfigException catch (e, st) {
    AppLogger.error(
      'Bootstrap',
      'Invalid build config',
      error: e,
      stackTrace: st,
    );
    runApp(ConfigErrorApp(message: e.message));
    return;
  }

  // Só nos runs de ferramenta/E2E (Maestro, DOM): forçar a semântica no web
  // faz o <input> do campo de texto perder o foco quando um overlay de
  // sugestões entra na árvore (Flutter 3.47).
  if (kIsWeb && config.enableWebSemantics) {
    SemanticsBinding.instance.ensureSemantics();
  }

  final deps = AppDependencies.create(
    config,
    createSecureKeyValueStore(config),
  );
  // Nunca lança: storage ausente/erro mantém o padrão (100%).
  await deps.fontScaleController.load();
  final authNotifier = deps.authNotifier;
  authNotifier.setState(AuthRouteState.restoring, notify: false);
  final router = buildRouter(authNotifier);

  runApp(MyApp(router: router, deps: deps));
  unawaited(_restoreAuthOnBoot(config, deps, authNotifier));
}

Future<void> _restoreAuthOnBoot(
  AppConfig config,
  AppDependencies deps,
  AuthNotifier authNotifier,
) async {
  try {
    if (config.resetStorageOnBoot) {
      await deps.storage.clearProvisioning();
      AppLogger.info('Bootstrap', 'Storage namespace reset');
    }
    await deps.authService.initializeAuthState();
  } catch (e, st) {
    debugPrint('[AuthDebug] Unexpected bootstrap error: $e\n$st');
    AppLogger.error(
      'Bootstrap',
      'Unexpected auth bootstrap error',
      error: e,
      stackTrace: st,
    );
    authNotifier.setState(AuthRouteState.storageError);
  }
  AppLogger.info(
    'Bootstrap',
    'Auth state restored: ${authNotifier.state.name}',
  );
}

class MyApp extends StatelessWidget {
  final GoRouter router;
  final AppDependencies deps;

  const MyApp({super.key, required this.router, required this.deps});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppDependencies>.value(value: deps),
        Provider<ServiceOrderRepository>.value(
          value: deps.serviceOrderRepository,
        ),
        Provider<ServiceOrderPhotoRepository>.value(
          value: deps.serviceOrderPhotoRepository,
        ),
        Provider<CustomerDeviceRepository>.value(
          value: deps.customerDeviceRepository,
        ),
        Provider<CustomerRepository>.value(value: deps.customerRepository),
        Provider<CatalogRepository>.value(value: deps.catalogRepository),
        Provider<NotificationTemplateRepository>.value(
          value: deps.notificationTemplateRepository,
        ),
        Provider<WhatsAppSessionRepository>.value(
          value: deps.whatsAppSessionRepository,
        ),
        Provider<LabelScanSetup?>.value(
          value: LabelScanSetup.create(deps.labelScanRepository, deps.config),
        ),
        ChangeNotifierProvider<AuthNotifier>.value(value: deps.authNotifier),
        Provider<AuthService>.value(value: deps.authService),
        ChangeNotifierProvider<FontScaleController>.value(
          value: deps.fontScaleController,
        ),
        ChangeNotifierProvider(create: (_) => WsDrawerController()),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: WsTheme.light(
          disablePageTransitions: deps.config.enableWebSemantics,
        ),
        scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
        routerConfig: router,
        builder: (context, child) => ListenableBuilder(
          listenable: deps.fontScaleController,
          builder: (context, _) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(deps.fontScaleController.scale),
            ),
            child: UiMessageListener(
              source: deps.uiMessages,
              child: WsTheme.mobileFieldDensity(
                context,
                child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        ),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
      ),
    );
  }
}
