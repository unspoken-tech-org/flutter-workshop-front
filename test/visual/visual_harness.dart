import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/notification_template/notification_template_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/services/auth/auth_service.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:provider/provider.dart';

import '../support/fakes/fake_auth_service.dart';
import '../support/fakes/fake_catalog_repository.dart';
import '../support/fakes/fake_customer_repository.dart';
import '../support/fakes/fake_notification_template_repository.dart';
import '../support/fakes/fake_service_order_photo_repository.dart';
import '../support/fakes/fake_service_order_repositories.dart';
import '../support/fakes/fake_whatsapp_session_repository.dart';
import '../support/in_memory_secure_key_value_store.dart';

const Map<String, Size> viewportPresets = {
  'desktop': Size(1280, 900),
  'mobile': Size(390, 844),
  '360': Size(360, 800),
};

class VisualScenario {
  const VisualScenario({
    required this.builder,
    this.afterPump,
    this.useSnackBarKey = false,
    this.fullApp = false,
  });

  final Widget Function() builder;
  final Future<void> Function(WidgetTester tester)? afterPump;
  final bool useSnackBarKey;

  /// Quando `true`, [builder] já retorna um `MaterialApp` próprio (ex.: `ConfigErrorApp`).
  final bool fullApp;
}

Future<void> pumpFrames(WidgetTester tester, {int count = 10}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

bool matchesScenario(String scenarioName, String filter) {
  if (filter.isEmpty) return true;
  if (filter.endsWith('*')) {
    return scenarioName.startsWith(filter.substring(0, filter.length - 1));
  }
  return scenarioName == filter;
}

/// Empacota uma página com o conjunto padrão de providers usados no app.
Widget wrapWithProviders({
  required Widget child,
  ServiceOrderRepository? serviceOrderRepository,
  ServiceOrderPhotoRepository? serviceOrderPhotoRepository,
  CustomerDeviceRepository? customerDeviceRepository,
  CustomerRepository? customerRepository,
  CatalogRepository? catalogRepository,
  WhatsAppSessionRepository? whatsAppSessionRepository,
  NotificationTemplateRepository? notificationTemplateRepository,
  AuthService? authService,
  AuthNotifier? authNotifier,
  FontScaleController? fontScaleController,
  WsDrawerController? drawerController,
}) {
  return MultiProvider(
    providers: [
      Provider<ServiceOrderRepository>.value(
        value: serviceOrderRepository ?? FakeServiceOrderRepository(),
      ),
      Provider<ServiceOrderPhotoRepository>.value(
        value: serviceOrderPhotoRepository ?? FakeServiceOrderPhotoRepository(),
      ),
      Provider<CustomerDeviceRepository>.value(
        value: customerDeviceRepository ?? FakeCustomerDeviceRepository(),
      ),
      Provider<CustomerRepository>.value(
        value: customerRepository ?? FakeCustomerRepository(),
      ),
      Provider<CatalogRepository>.value(
        value: catalogRepository ?? FakeCatalogRepository(),
      ),
      Provider<WhatsAppSessionRepository>.value(
        value: whatsAppSessionRepository ?? FakeWhatsAppSessionRepository(),
      ),
      Provider<NotificationTemplateRepository>.value(
        value:
            notificationTemplateRepository ??
            FakeNotificationTemplateRepository(),
      ),
      Provider<AuthService>.value(value: authService ?? FakeAuthService()),
      ChangeNotifierProvider<AuthNotifier>.value(
        value:
            authNotifier ??
            AuthNotifier(initialState: AuthRouteState.authenticated),
      ),
      ChangeNotifierProvider<FontScaleController>.value(
        value:
            fontScaleController ??
            FontScaleController(InMemorySecureKeyValueStore()),
      ),
      ChangeNotifierProvider<WsDrawerController>.value(
        value: drawerController ?? WsDrawerController(),
      ),
    ],
    child: child,
  );
}

/// Abre um dialog diretamente sobre um [Scaffold] limpo no primeiro frame.
/// Útil para capturar modais isolados sem depender de encadear cliques.
class DialogHost extends StatefulWidget {
  const DialogHost({super.key, required this.onShow, this.backgroundChild});

  final Future<void> Function(BuildContext context) onShow;
  final Widget? backgroundChild;

  @override
  State<DialogHost> createState() => _DialogHostState();
}

class _DialogHostState extends State<DialogHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(widget.onShow(context));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.backgroundChild ??
        const Scaffold(backgroundColor: WsColors.surfaceSubtle);
  }
}

class CatalogSection extends StatelessWidget {
  const CatalogSection({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(WsSpacing.md),
      decoration: BoxDecoration(
        color: WsColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: WsSpacing.sm,
        children: [
          Text(title, style: WsTextStyles.sectionTitle),
          Wrap(
            spacing: WsSpacing.sm,
            runSpacing: WsSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: children,
          ),
        ],
      ),
    );
  }
}

class LabeledChip extends StatelessWidget {
  const LabeledChip({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: WsSpacing.xs,
      children: [
        child,
        Text(label, style: WsTextStyles.caption),
      ],
    );
  }
}
