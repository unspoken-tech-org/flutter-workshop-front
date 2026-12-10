import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';
import 'package:flutter_workshop_front/widgets/core/ws_scaffold.dart';
import 'package:provider/provider.dart';

import '../../support/in_memory_secure_key_value_store.dart';
import '../../support/widget_test_harness.dart';

/// Grafo real de [AppDependencies], trocando só o [UpdateService].
AppDependencies dependenciesWith(UpdateService updateService) {
  final base = AppDependencies.create(
    AppConfig.fromValues(
      baseUrl: 'https://api.test',
      devApiKey: 'dev-key',
      isReleaseMode: false,
      isDebugMode: true,
    ),
    InMemorySecureKeyValueStore(),
  );
  return AppDependencies(
    config: base.config,
    storage: base.storage,
    authNotifier: base.authNotifier,
    authService: base.authService,
    fontScaleController: base.fontScaleController,
    serviceOrderRepository: base.serviceOrderRepository,
    customerDeviceRepository: base.customerDeviceRepository,
    customerRepository: base.customerRepository,
    catalogRepository: base.catalogRepository,
    notificationTemplateRepository: base.notificationTemplateRepository,
    whatsAppSessionRepository: base.whatsAppSessionRepository,
    updateService: updateService,
    uiMessages: base.uiMessages,
  );
}

/// Monta o scaffold e abre o menu "Sistema e Conta" (celular: ícone no
/// AppBar; desktop: cartão da sidebar).
Future<void> openSystemMenu(
  WidgetTester tester, {
  required bool isAndroid,
  required Size surfaceSize,
  required double textScale,
}) async {
  final deps = dependenciesWith(UpdateService(isAndroid: isAndroid));
  await pumpAppWidget(
    tester,
    Provider<AppDependencies>.value(
      value: deps,
      child: const WsScaffold(child: Text('conteudo')),
    ),
    surfaceSize: surfaceSize,
    textScaler: TextScaler.linear(textScale),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Sistema e Conta'));
  await tester.pumpAndSettle();
}

List<String?> menuValues(List<PopupMenuEntry<String>> items) =>
    items.whereType<PopupMenuItem<String>>().map((item) => item.value).toList();

bool hasAdjacentDividers(List<PopupMenuEntry<String>> items) => [
  for (var i = 1; i < items.length; i++)
    if (items[i - 1] is PopupMenuDivider && items[i] is PopupMenuDivider) i,
].isNotEmpty;

void main() {
  const sizes = [Size(360, 740), Size(411, 860), Size(1920, 1080)];
  const scales = [1.0, 1.25];

  group('WsScaffold menu Sistema e Conta', () {
    for (final size in sizes) {
      for (final scale in scales) {
        final label = '${size.width.toInt()} px, escala $scale';

        testWidgets('mostra Atualizações fora do Android ($label)', (
          tester,
        ) async {
          await openSystemMenu(
            tester,
            isAndroid: false,
            surfaceSize: size,
            textScale: scale,
          );

          expect(find.text('Logout'), findsOneWidget);
          expect(find.text('Atualizações'), findsOneWidget);
        });

        testWidgets('esconde Atualizações no Android ($label)', (tester) async {
          await openSystemMenu(
            tester,
            isAndroid: true,
            surfaceSize: size,
            textScale: scale,
          );

          expect(find.text('Logout'), findsOneWidget);
          expect(find.text('Atualizações'), findsNothing);
        });
      }
    }
  });

  group('systemMenuItems', () {
    test('mantém a ordem completa quando há atualizações e logs', () {
      final items = systemMenuItems(showUpdates: true, showLogs: true);

      expect(menuValues(items), ['settings', 'updates', 'logs', 'logout']);
      expect(items.whereType<PopupMenuDivider>(), hasLength(2));
      expect(hasAdjacentDividers(items), isFalse);
    });

    test('sem atualizações nem logs, deixa um único divisor', () {
      final items = systemMenuItems(showUpdates: false, showLogs: false);

      expect(menuValues(items), ['settings', 'logout']);
      expect(items.whereType<PopupMenuDivider>(), hasLength(1));
      expect(hasAdjacentDividers(items), isFalse);
    });

    test('sem atualizações, mantém o grupo de logs entre dois divisores', () {
      final items = systemMenuItems(showUpdates: false, showLogs: true);

      expect(menuValues(items), ['settings', 'logs', 'logout']);
      expect(items.whereType<PopupMenuDivider>(), hasLength(2));
      expect(hasAdjacentDividers(items), isFalse);
    });
  });
}
