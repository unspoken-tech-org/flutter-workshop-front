import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/security/auth_notifier.dart';
import 'package:flutter_workshop_front/repositories/catalog/catalog_repository.dart';
import 'package:flutter_workshop_front/repositories/customer/customer_repository.dart';
import 'package:flutter_workshop_front/repositories/customer_device/customer_device_repository.dart';
import 'package:flutter_workshop_front/repositories/notification_template/notification_template_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order/service_order_repository.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/services/auth/auth_service.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_icon.dart';
import 'package:go_router/go_router.dart';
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
    this.mobileViewportOnly = false,
  });

  final Widget Function() builder;
  final Future<void> Function(WidgetTester tester)? afterPump;
  final bool useSnackBarKey;

  /// Quando `true`, [builder] já retorna um `MaterialApp` próprio (ex.: `ConfigErrorApp`).
  final bool fullApp;

  /// No celular, captura só o viewport: painéis e avisos presos ao rodapé
  /// (sheet "Mais", SnackBar) ficam fora de contexto na página inteira.
  final bool mobileViewportOnly;
}

/// `builder` do `MaterialApp` das capturas: o mesmo ajuste de campos que o app
/// aplica no celular.
Widget visualAppBuilder(BuildContext context, Widget? child) =>
    WsTheme.mobileFieldDensity(context, child ?? const SizedBox.shrink());

/// Monta [scenario] dentro de um [RepaintBoundary] com [boundaryKey] e roda os
/// passos dele, no viewport já configurado.
Future<void> pumpVisualScenario(
  WidgetTester tester,
  VisualScenario scenario, {
  required GlobalKey boundaryKey,
}) async {
  final Widget root = scenario.fullApp
      ? scenario.builder()
      : MaterialApp(
          debugShowCheckedModeBanner: false,
          navigatorKey: scenario.useSnackBarKey
              ? SnackBarUtil().navigatorKey
              : null,
          scaffoldMessengerKey: scenario.useSnackBarKey
              ? SnackBarUtil().scaffoldKey
              : null,
          theme: WsTheme.light(disablePageTransitions: true),
          builder: visualAppBuilder,
          home: scenario.builder(),
        );

  await tester.pumpWidget(RepaintBoundary(key: boundaryKey, child: root));
  await precacheVisualAssets(tester);
  await pumpFrames(tester);
  await scenario.afterPump?.call(tester);
}

/// Decodifica o ícone do WhatsApp antes da captura. Sem isso ele só aparecia
/// depois que um cenário anterior o deixasse no cache de imagens.
Future<void> precacheVisualAssets(WidgetTester tester) async {
  await tester.runAsync(
    () => precacheImage(
      const AssetImage(WhatsAppIcon.assetPath),
      tester.element(find.byType(WidgetsApp).first),
    ),
  );
  await tester.pump();
}

/// Põe no cache uma "foto" sintética para cada URL: os testes não têm rede e
/// a grade mostraria só o aviso de erro.
Future<void> cacheSyntheticPhotos(
  WidgetTester tester,
  Iterable<String> urls,
) async {
  const backgrounds = [
    WsColors.primaryLight,
    WsColors.warningBorder,
    WsColors.secondaryLight,
  ];
  for (final (index, url) in urls.indexed) {
    final image = await tester.runAsync(
      () => _paintSyntheticPhoto(backgrounds[index % backgrounds.length]),
    );
    final provider = NetworkImage(url);
    imageCache.putIfAbsent(
      provider,
      () =>
          OneFrameImageStreamCompleter(Future.value(ImageInfo(image: image!))),
    );
    addTearDown(() => imageCache.evict(provider));
  }
  await tester.pump();
}

/// Desenho simples de um notebook sobre a bancada.
Future<ui.Image> _paintSyntheticPhoto(Color background) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  Paint fill(Color color) => Paint()..color = color;
  canvas
    ..drawRect(const Rect.fromLTWH(0, 0, 320, 240), fill(background))
    ..drawRect(const Rect.fromLTWH(0, 180, 320, 60), fill(WsColors.textMuted))
    ..drawRRect(
      RRect.fromLTRBR(80, 50, 240, 160, const Radius.circular(8)),
      fill(WsColors.dark),
    )
    ..drawRect(const Rect.fromLTWH(90, 60, 140, 90), fill(WsColors.primary))
    ..drawRRect(
      RRect.fromLTRBR(60, 160, 260, 184, const Radius.circular(6)),
      fill(WsColors.borderStrong),
    );
  return recorder.endRecording().toImage(320, 240);
}

/// Monta [child] sob uma rota nomeada empilhada, para o shell mostrar o título
/// real e o botão voltar. Dentro de um [GoRouter] já existente (goldens
/// desktop), devolve o filho sem camada extra.
class VisualRouteHost extends StatefulWidget {
  const VisualRouteHost({
    super.key,
    required this.routeName,
    required this.child,
  });

  final String routeName;
  final Widget child;

  @override
  State<VisualRouteHost> createState() => _VisualRouteHostState();
}

class _VisualRouteHostState extends State<VisualRouteHost> {
  late final GoRouter _router = GoRouter(
    initialLocation: '/current',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const SizedBox.shrink(),
        routes: [
          GoRoute(
            path: 'current',
            name: widget.routeName,
            builder: (_, _) => widget.child,
          ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    if (GoRouter.maybeOf(context) != null) return widget.child;
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: WsTheme.light(disablePageTransitions: true),
      builder: visualAppBuilder,
      routerConfig: _router,
    );
  }
}

Future<void> pumpFrames(WidgetTester tester, {int count = 10}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Expande a altura do viewport para capturar o conteúdo vertical completo de
/// telas com scroll (`SingleChildScrollView`, `ListView`, `CustomScrollView`),
/// preservando a largura do preset (breakpoints responsivos) e respeitando um
/// teto de segurança [maxHeight].
Future<void> expandViewportToFullPage(
  WidgetTester tester,
  Size baseSize, {
  double maxHeight = 4800,
}) async {
  final dpr = tester.view.devicePixelRatio;
  var currentHeight = baseSize.height;

  // Até 2 passadas para acomodar listas lazy que recalculam maxScrollExtent.
  for (var pass = 0; pass < 2; pass++) {
    double maxOverflow = 0;
    for (final element in find.byType(Scrollable).evaluate()) {
      final state = (element as StatefulElement).state;
      if (state is! ScrollableState) continue;
      final position = state.position;
      if (position.axis != Axis.vertical) continue;
      if (!position.hasContentDimensions) continue;
      final extent = position.maxScrollExtent;
      if (extent.isFinite && extent > maxOverflow) {
        maxOverflow = extent;
      }
    }

    if (maxOverflow <= 1.0) break;

    final targetHeight = (currentHeight + maxOverflow + 16).clamp(
      baseSize.height,
      maxHeight,
    );
    if (targetHeight <= currentHeight + 1.0) break;

    currentHeight = targetHeight;
    tester.view.physicalSize = Size(baseSize.width * dpr, currentHeight * dpr);
    await pumpFrames(tester);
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
