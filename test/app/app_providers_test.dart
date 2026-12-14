import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/app_route.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/main.dart';
import 'package:flutter_workshop_front/pages/home/home_page.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/notification_template/notification_template_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/services/auth/auth_service.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../support/in_memory_secure_key_value_store.dart';

void main() {
  testWidgets(
    'MyApp entrega todos os repositórios que as telas vivas leem do Provider',
    (tester) async {
      final deps = AppDependencies.create(
        AppConfig.fromValues(
          baseUrl: 'https://api.test',
          devApiKey: 'dev-key',
          isReleaseMode: false,
          isDebugMode: true,
        ),
        InMemorySecureKeyValueStore(),
      );
      deps.authNotifier.setState(AuthRouteState.authenticated, notify: false);

      final router = buildRouter(
        deps.authNotifier,
        routesOverride: [
          GoRoute(
            path: HomePage.route,
            builder: (context, state) => Builder(
              builder: (context) {
                // Lido por telas vivas (home, OS, clientes, configurações).
                context.read<AppDependencies>();
                context.read<ServiceOrderRepository>();
                context.read<ServiceOrderPhotoRepository>();
                context.read<CustomerDeviceRepository>();
                context.read<CustomerRepository>();
                context.read<CatalogRepository>();
                context.read<NotificationTemplateRepository>();
                context.read<WhatsAppSessionRepository>();
                context.read<AuthService>();
                context.read<AuthNotifier>();
                return const Scaffold(body: Text('providers-ok'));
              },
            ),
          ),
        ],
      );

      await tester.pumpWidget(MyApp(router: router, deps: deps));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('providers-ok'), findsOneWidget);
    },
  );
}
