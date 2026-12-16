import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/core/di/app_dependencies.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_update.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/pages/settings/settings_page.dart';
import 'package:flutter_workshop_front/repositories/notification_template/notification_template_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:flutter_workshop_front/widgets/form_fields/notification_template_field.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../support/fakes/fake_notification_template_repository.dart';
import '../../support/fakes/fake_whatsapp_session_repository.dart';
import '../../support/fixtures/notification_template_fixture.dart';
import '../../support/fixtures/whatsapp_session_fixture.dart';
import '../../support/in_memory_secure_key_value_store.dart';
import '../../support/widget_test_harness.dart';

void main() {
  const createdKey = 'SERVICE_ORDER_CREATED';
  const readyKey = 'SERVICE_ORDER_READY';

  Widget buildPage(
    NotificationTemplateRepository repository, {
    WhatsAppSessionRepository? whatsAppRepository,
    TextScaler? textScaler,
  }) {
    return MultiProvider(
      providers: [
        Provider<NotificationTemplateRepository>.value(value: repository),
        Provider<WhatsAppSessionRepository>.value(
          value: whatsAppRepository ?? FakeWhatsAppSessionRepository(),
        ),
        ChangeNotifierProvider<FontScaleController>.value(
          value: FontScaleController(InMemorySecureKeyValueStore()),
        ),
        ChangeNotifierProvider(create: (_) => WsDrawerController()),
      ],
      child: MaterialApp(
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
        home: const SettingsPage(),
      ),
    );
  }

  testWidgets('mostra os dois templates com prévia renderizada', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1400));
    await tester.pumpWidget(
      buildPage(
        FakeNotificationTemplateRepository(
          listResult: Ok(buildNotificationTemplates()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Configurações'), findsOneWidget);
    expect(find.text('Mensagens'), findsOneWidget);
    expect(find.text('Nova OS criada'), findsOneWidget);
    expect(find.text('Aparelho pronto'), findsOneWidget);
    expect(find.text('Envio automático ativo'), findsNWidgets(2));
    expect(
      find.text(
        'Olá Maria Silva, recebemos seu Micro-ondas Brastemp (OS #1042). '
        'Assim que houver novidade, avisaremos por aqui!',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Olá Maria Silva, seu Micro-ondas Brastemp (OS #1042) está pronto '
        'para retirada! Valor: R\$ 180,00.',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('settings.messages.$createdKey.card'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('settings.messages.$readyKey.card'),
      findsOneWidget,
    );
  });

  testWidgets('toggle, salvar e restaurar chamam a API e atualizam a tela', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1600));
    final current = {
      for (final template in buildNotificationTemplates())
        template.key: template,
    };
    final updates = <NotificationTemplateUpdate>[];
    final repository = FakeNotificationTemplateRepository(
      listResult: Ok(buildNotificationTemplates()),
      onUpdate: (key, update) async {
        updates.add(update);
        final updated = applyNotificationTemplateUpdate(current[key]!, update);
        current[key] = updated;
        return Ok(updated);
      },
    );

    await tester.pumpWidget(buildPage(repository));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.bySemanticsIdentifier('settings.messages.$createdKey.enabled'),
        matching: find.byType(Switch),
      ),
    );
    await tester.pumpAndSettle();

    expect(updates.single.toJson(), {'enabled': false});
    expect(find.text('Envio automático desativado'), findsOneWidget);

    await tester.enterText(
      find.bySemanticsIdentifier('settings.messages.$createdKey.body'),
      '  Olá {cliente}, seu {aparelho} chegou!  ',
    );
    await tester.pump();

    expect(
      find.text('Olá Maria Silva, seu Micro-ondas Brastemp chegou!'),
      findsOneWidget,
    );

    await tester.tap(
      find.bySemanticsIdentifier('settings.messages.$createdKey.save'),
    );
    await tester.pumpAndSettle();

    expect(updates.last.toJson(), {
      'body': 'Olá {cliente}, seu {aparelho} chegou!',
    });
    final editable = tester.widget<EditableText>(
      find.descendant(
        of: find.bySemanticsIdentifier('settings.messages.$createdKey.body'),
        matching: find.byType(EditableText),
      ),
    );
    expect(
      (editable.controller as NotificationTemplateController).templateText,
      'Olá {cliente}, seu {aparelho} chegou!',
    );

    await tester.tap(
      find.bySemanticsIdentifier('settings.messages.$createdKey.restore'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Substituir pela mensagem padrão?'), findsOneWidget);

    await tester.tap(
      find.bySemanticsIdentifier(
        'settings.messages.$createdKey.restoreDialog.confirm',
      ),
    );
    await tester.pumpAndSettle();

    expect(updates.last.toJson(), {'restoreDefault': true});
    final restored = tester.widget<EditableText>(
      find.descendant(
        of: find.bySemanticsIdentifier('settings.messages.$createdKey.body'),
        matching: find.byType(EditableText),
      ),
    );
    expect(
      (restored.controller as NotificationTemplateController).templateText,
      serviceOrderCreatedBody,
    );
  });

  testWidgets('falha de carregamento mostra erro e permite tentar de novo', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1400));
    var fail = true;
    final repository = FakeNotificationTemplateRepository(
      onList: () async {
        return fail
            ? const Err(NetworkFailure())
            : Ok(buildNotificationTemplates());
      },
    );

    await tester.pumpWidget(buildPage(repository));
    await tester.pumpAndSettle();

    expect(
      find.text('Não foi possível carregar as mensagens.'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('settings.messages.retry'),
      findsOneWidget,
    );

    fail = false;
    await tester.tap(find.bySemanticsIdentifier('settings.messages.retry'));
    await tester.pumpAndSettle();

    expect(find.text('Nova OS criada'), findsOneWidget);
    expect(find.text('Aparelho pronto'), findsOneWidget);
  });

  testWidgets('cada card expõe chips de placeholder e prévia próprios', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1600));
    await tester.pumpWidget(
      buildPage(
        FakeNotificationTemplateRepository(
          listResult: Ok(buildNotificationTemplates()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final key in [createdKey, readyKey]) {
      expect(
        find.bySemanticsIdentifier('settings.messages.$key.body'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('settings.messages.$key.preview'),
        findsOneWidget,
      );
      for (final placeholder in [
        'cliente',
        'os',
        'aparelho',
        'valor',
        'saldo',
      ]) {
        expect(
          find.bySemanticsIdentifier(
            'settings.messages.$key.placeholder.$placeholder',
          ),
          findsOneWidget,
        );
      }
    }
  });

  testWidgets('layout compacto mostra os controles sem estourar', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(420, 900));
    await tester.pumpWidget(
      buildPage(
        FakeNotificationTemplateRepository(
          listResult: Ok(buildNotificationTemplates()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      find.bySemanticsIdentifier('settings.messages.$createdKey.body'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('settings.messages.$createdKey.save'),
      findsOneWidget,
    );
  });

  testWidgets('sem WhatsApp conectado trava ligar toggles e mostra o aviso', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1600));
    await tester.pumpWidget(
      buildPage(
        FakeNotificationTemplateRepository(
          listResult: Ok([
            for (final t in buildNotificationTemplates())
              buildNotificationTemplate(
                key: t.key,
                body: t.body,
                defaultBody: t.defaultBody,
                enabled: false,
              ),
          ]),
        ),
        whatsAppRepository: FakeWhatsAppSessionRepository(
          statusResult: Ok(
            buildWhatsAppSession(
              connected: false,
              status: WhatsAppSession.statusStopped,
              phone: null,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.blockedNotice'),
      findsOneWidget,
    );
    expect(
      find.textContaining('A sessão do WhatsApp caiu ou está desconectada'),
      findsWidgets,
    );

    final toggle = tester.widget<Switch>(
      find.descendant(
        of: find.bySemanticsIdentifier('settings.messages.$createdKey.enabled'),
        matching: find.byType(Switch),
      ),
    );
    expect(toggle.onChanged, isNull);
  });

  testWidgets('WhatsApp conectado libera os toggles de envio automático', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1440, 1600));
    await tester.pumpWidget(
      buildPage(
        FakeNotificationTemplateRepository(
          listResult: Ok(buildNotificationTemplates()),
        ),
        whatsAppRepository: FakeWhatsAppSessionRepository(
          statusResult: Ok(buildWhatsAppSession()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier('settings.messages.whatsapp.blockedNotice'),
      findsNothing,
    );
    final toggle = tester.widget<Switch>(
      find.descendant(
        of: find.bySemanticsIdentifier('settings.messages.$createdKey.enabled'),
        matching: find.byType(Switch),
      ),
    );
    expect(toggle.onChanged, isNotNull);
  });

  testWidgets('preserva rascunho e foco do editor ao cruzar o breakpoint', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1280, 1600));
    await tester.pumpWidget(
      buildPage(
        FakeNotificationTemplateRepository(
          listResult: Ok(buildNotificationTemplates()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final bodyFinder = find.bySemanticsIdentifier(
      'settings.messages.$createdKey.body',
    );
    await tester.enterText(bodyFinder, 'Olá {cliente}, rascunho novo');
    await tester.pump();
    final editableBefore = tester.widget<EditableText>(
      find.descendant(of: bodyFinder, matching: find.byType(EditableText)),
    );
    editableBefore.focusNode.requestFocus();
    await tester.pump();
    expect(editableBefore.focusNode.hasFocus, isTrue);

    tester.view.physicalSize = const Size(390, 1600);
    await tester.pump();

    final editableAfter = tester.widget<EditableText>(
      find.descendant(of: bodyFinder, matching: find.byType(EditableText)),
    );
    expect(
      (editableAfter.controller as NotificationTemplateController).templateText,
      'Olá {cliente}, rascunho novo',
    );
    expect(find.text('Olá Maria Silva, rascunho novo'), findsOneWidget);
    expect(editableAfter.focusNode.hasFocus, isTrue);
  });

  testWidgets('mostra a versão instalada no fim da tela, abaixo das seções', (
    tester,
  ) async {
    PackageInfo.setMockInitialValues(
      appName: 'Workshop',
      packageName: 'br.com.workshop',
      version: '2.4.0',
      buildNumber: '1',
      buildSignature: '',
    );
    configureDesktopTestViewport(tester, size: const Size(1440, 1400));
    await tester.pumpWidget(
      buildPage(
        FakeNotificationTemplateRepository(
          listResult: Ok(buildNotificationTemplates()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final version = find.bySemanticsIdentifier('settings.appVersion');
    expect(find.text('Versão 2.4.0'), findsOneWidget);
    final lastSection = find.bySemanticsIdentifier(
      'settings.messages.$readyKey.card',
    );
    expect(
      tester.getTopLeft(version).dy,
      greaterThan(tester.getBottomLeft(lastSection).dy),
    );
  });

  testWidgets('num build de RC mostra a versão completa da tag', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(360, 2400));
    final deps = AppDependencies.create(
      AppConfig.fromValues(
        baseUrl: 'https://api.test',
        releaseTag: 'v2.7.0-rc.10-qa',
        isReleaseMode: false,
      ),
      InMemorySecureKeyValueStore(),
    );
    await tester.pumpWidget(
      Provider<AppDependencies>.value(
        value: deps,
        child: buildPage(
          FakeNotificationTemplateRepository(
            listResult: Ok(buildNotificationTemplates()),
          ),
          textScaler: const TextScaler.linear(1.25),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Versão 2.7.0-rc.10-qa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [360.0, 390.0, 411.0, 800.0, 1280.0]) {
    for (final textScale in [1.0, 1.25]) {
      testWidgets(
        'tela inteira sem estouro em ${width.toInt()} px, escala $textScale',
        (tester) async {
          configureDesktopTestViewport(tester, size: Size(width, 800));
          await tester.pumpWidget(
            buildPage(
              FakeNotificationTemplateRepository(
                listResult: Ok(buildNotificationTemplates()),
              ),
              textScaler: TextScaler.linear(textScale),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  group('SettingsPage mobile 390px (WORKS-146)', () {
    const createdKey = 'SERVICE_ORDER_CREATED';
    const readyKey = 'SERVICE_ORDER_READY';

    Future<void> pumpMobileSettings(
      WidgetTester tester, {
      NotificationTemplateRepository? templates,
      WhatsAppSessionRepository? whatsApp,
      FontScaleController? fontScaleController,
      TextScaler textScaler = const TextScaler.linear(1),
      double keyboardInset = 0,
      bool settle = true,
    }) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboardInset);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });
      final controller =
          fontScaleController ??
          FontScaleController(InMemorySecureKeyValueStore());
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<NotificationTemplateRepository>.value(
              value:
                  templates ??
                  FakeNotificationTemplateRepository(
                    listResult: Ok(buildNotificationTemplates()),
                  ),
            ),
            Provider<WhatsAppSessionRepository>.value(
              value: whatsApp ?? FakeWhatsAppSessionRepository(),
            ),
            ChangeNotifierProvider<FontScaleController>.value(
              value: controller,
            ),
            ChangeNotifierProvider(create: (_) => WsDrawerController()),
          ],
          child: MaterialApp.router(
            theme: WsTheme.light(disablePageTransitions: true),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
            routerConfig: GoRouter(
              initialLocation: '/settings',
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const SizedBox.shrink(),
                  routes: [
                    GoRoute(
                      path: 'settings',
                      name: SettingsPage.route,
                      builder: (_, _) => const SettingsPage(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('mostra barra superior, cards compactos e ações lado a lado', (
      tester,
    ) async {
      PackageInfo.setMockInitialValues(
        appName: 'Workshop',
        packageName: 'br.com.workshop',
        version: '2.5.0',
        buildNumber: '1',
        buildSignature: '',
      );
      await pumpMobileSettings(tester);

      expect(find.text('Configurações'), findsOneWidget);
      expect(
        find.text('Preferências da oficina e mensagens automáticas.'),
        findsNothing,
      );
      expect(find.bySemanticsIdentifier('navigation.back'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('settings.fontScale.card'),
        findsOneWidget,
      );
      expect(find.text('Tamanho da fonte'), findsOneWidget);
      expect(find.text('PRÉVIA AO VIVO'), findsOneWidget);
      expect(
        find.text('Preferência salva apenas neste dispositivo.'),
        findsOneWidget,
      );
      for (final key in ['compact', 'standard', 'large', 'extra_large']) {
        expect(
          find.bySemanticsIdentifier('settings.fontScale.option.$key'),
          findsOneWidget,
        );
      }

      expect(find.text('Conexão do WhatsApp'), findsOneWidget);
      expect(find.text('Conectado'), findsOneWidget);
      expect(find.text('Número conectado: (11) 98765-4321'), findsOneWidget);
      expect(
        find.text(
          'Este é o número usado nos envios automáticos de Nova OS e '
          'Aparelho pronto.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'O número está conectado e pronto para enviar as mensagens automáticas.',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('settings.messages.whatsapp.disconnect'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('settings.messages.whatsapp.refresh'),
        findsOneWidget,
      );
      final disconnectRect = tester.getRect(
        find.bySemanticsIdentifier('settings.messages.whatsapp.disconnect'),
      );
      final refreshRect = tester.getRect(
        find.bySemanticsIdentifier('settings.messages.whatsapp.refresh'),
      );
      expect(disconnectRect.height, greaterThanOrEqualTo(44));
      expect(refreshRect.width, 44);
      expect(refreshRect.height, 44);
      expect(refreshRect.left, greaterThan(disconnectRect.right));

      expect(find.text('Mensagens'), findsOneWidget);
      expect(find.text('Nova OS criada'), findsOneWidget);
      expect(find.text('Aparelho pronto'), findsOneWidget);
      expect(find.text('Versão 2.5.0'), findsOneWidget);

      for (final key in [createdKey, readyKey]) {
        expect(
          find.bySemanticsIdentifier('settings.messages.$key.card'),
          findsOneWidget,
        );
        final placeholderRect = tester.getRect(
          find.bySemanticsIdentifier(
            'settings.messages.$key.placeholder.cliente',
          ),
        );
        expect(placeholderRect.height, greaterThanOrEqualTo(40));
        final restoreRect = tester.getRect(
          find.bySemanticsIdentifier('settings.messages.$key.restore'),
        );
        final saveRect = tester.getRect(
          find.bySemanticsIdentifier('settings.messages.$key.save'),
        );
        expect(restoreRect.height, greaterThanOrEqualTo(44));
        expect(saveRect.height, greaterThanOrEqualTo(44));
        expect(restoreRect.top, saveRect.top);
        expect((restoreRect.width - saveRect.width).abs(), lessThan(1.5));
        expect(restoreRect.right, lessThan(saveRect.left));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('grade 2x2 de fonte, seleção e restaurar padrão', (
      tester,
    ) async {
      final store = InMemorySecureKeyValueStore();
      final controller = FontScaleController(store);
      await pumpMobileSettings(tester, fontScaleController: controller);

      final compactRect = tester.getRect(
        find.bySemanticsIdentifier('settings.fontScale.option.compact'),
      );
      final standardRect = tester.getRect(
        find.bySemanticsIdentifier('settings.fontScale.option.standard'),
      );
      final largeRect = tester.getRect(
        find.bySemanticsIdentifier('settings.fontScale.option.large'),
      );
      final extraRect = tester.getRect(
        find.bySemanticsIdentifier('settings.fontScale.option.extra_large'),
      );
      expect(standardRect.top, compactRect.top);
      expect(largeRect.top, greaterThan(compactRect.bottom));
      expect(extraRect.top, largeRect.top);
      expect(standardRect.left, greaterThan(compactRect.left));
      expect(
        find.bySemanticsIdentifier('settings.fontScale.reset'),
        findsNothing,
      );

      await tester.tap(
        find.bySemanticsIdentifier('settings.fontScale.option.large'),
      );
      await tester.pumpAndSettle();
      expect(controller.current, WsFontScale.large);
      expect(store.values[FontScaleController.storageKey], 'large');
      final resetFinder = find.bySemanticsIdentifier(
        'settings.fontScale.reset',
      );
      expect(resetFinder, findsOneWidget);
      final cardRect = tester.getRect(
        find.bySemanticsIdentifier('settings.fontScale.card'),
      );
      final resetRect = tester.getRect(resetFinder);
      expect(resetRect.left, lessThan(cardRect.center.dx));

      await tester.tap(resetFinder);
      await tester.pumpAndSettle();
      expect(controller.isDefault, isTrue);
      expect(
        find.bySemanticsIdentifier('settings.fontScale.reset'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Conexão do WhatsApp cobre todos os estados reais', (
      tester,
    ) async {
      final cases =
          <
            ({
              String name,
              WhatsAppSession? session,
              String? statusLabel,
              String? actionLabel,
              bool? actionEnabled,
              String? expectedText,
            })
          >[
            (
              name: 'desconectado',
              session: buildWhatsAppSession(
                connected: false,
                status: WhatsAppSession.statusStopped,
                phone: null,
              ),
              statusLabel: 'Desconectado',
              actionLabel: 'Conectar WhatsApp',
              actionEnabled: true,
              expectedText:
                  'Conecte o número que enviará as mensagens automáticas aos clientes.',
            ),
            (
              name: 'aguardando QR',
              session: buildWhatsAppSession(
                connected: false,
                status: WhatsAppSession.statusScanQrCode,
                phone: null,
              ),
              statusLabel: 'Aguardando QR Code',
              actionLabel: 'Conectar WhatsApp',
              actionEnabled: true,
              expectedText:
                  'Escaneie o QR Code com o celular da oficina para concluir a conexão.',
            ),
            (
              name: 'sessão caiu',
              session: buildWhatsAppSession(
                connected: false,
                status: WhatsAppSession.statusFailed,
                phone: null,
              ),
              statusLabel: 'Falha na conexão',
              actionLabel: 'Reconectar WhatsApp',
              actionEnabled: true,
              expectedText: 'Sessão do WhatsApp caiu',
            ),
            (
              name: 'desabilitado',
              session: buildWhatsAppSession(
                enabled: false,
                provider: 'noop',
                connected: false,
                status: WhatsAppSession.statusDisabled,
                phone: null,
              ),
              statusLabel: 'Desabilitado no ambiente',
              actionLabel: 'Conectar WhatsApp',
              actionEnabled: false,
              expectedText:
                  'O envio automático de WhatsApp está desabilitado neste ambiente. Nenhuma mensagem automática será enviada.',
            ),
            (
              name: 'indisponível',
              session: buildWhatsAppSession(
                connected: false,
                status: WhatsAppSession.statusUnavailable,
                phone: null,
              ),
              statusLabel: 'Serviço indisponível',
              actionLabel: 'Conectar WhatsApp',
              actionEnabled: true,
              expectedText:
                  'Não foi possível falar com o serviço de WhatsApp. Verifique o servidor e atualize o status.',
            ),
          ];

      for (final c in cases) {
        await pumpMobileSettings(
          tester,
          whatsApp: FakeWhatsAppSessionRepository(statusResult: Ok(c.session!)),
        );
        expect(find.text(c.statusLabel!), findsOneWidget, reason: c.name);
        expect(find.text(c.actionLabel!), findsOneWidget, reason: c.name);
        expect(find.text(c.expectedText!), findsWidgets, reason: c.name);
        expect(
          find.bySemanticsIdentifier('settings.messages.whatsapp.refresh'),
          findsOneWidget,
          reason: c.name,
        );
        final button = tester.widget<FilledButton>(
          find.descendant(
            of: find.bySemanticsIdentifier(
              'settings.messages.whatsapp.connect',
            ),
            matching: find.byType(FilledButton),
          ),
        );
        expect(button.onPressed != null, c.actionEnabled, reason: c.name);
        final buttonRect = tester.getRect(
          find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
        );
        expect(
          buttonRect.width,
          greaterThan(280),
          reason: '${c.name} deve ocupar a largura',
        );
        expect(tester.takeException(), isNull, reason: c.name);
      }
    });

    testWidgets('WhatsApp carregando e erro de status sem overflow', (
      tester,
    ) async {
      final pending = Completer<Result<WhatsAppSession>>();
      await pumpMobileSettings(
        tester,
        whatsApp: FakeWhatsAppSessionRepository(onStatus: () => pending.future),
        settle: false,
      );
      expect(find.text('Verificando...'), findsOneWidget);
      expect(find.text('Consultando a conexão do WhatsApp...'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await pumpMobileSettings(
        tester,
        whatsApp: FakeWhatsAppSessionRepository(
          statusResult: const Err(NetworkFailure()),
        ),
      );
      expect(find.text('Verificando...'), findsOneWidget);
      expect(
        find.text(
          'Não foi possível consultar a conexão do WhatsApp. Atualize o status e tente novamente.',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('settings.messages.whatsapp.connect'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'mensagens bloqueadas, carregando e erro ao carregar sem overflow',
      (tester) async {
        await pumpMobileSettings(
          tester,
          templates: FakeNotificationTemplateRepository(
            listResult: Ok([
              for (final template in buildNotificationTemplates())
                buildNotificationTemplate(
                  key: template.key,
                  body: template.body,
                  defaultBody: template.defaultBody,
                  enabled: false,
                ),
            ]),
          ),
          whatsApp: FakeWhatsAppSessionRepository(
            statusResult: Ok(
              buildWhatsAppSession(
                connected: false,
                status: WhatsAppSession.statusStopped,
                phone: null,
              ),
            ),
          ),
        );
        expect(
          find.bySemanticsIdentifier(
            'settings.messages.whatsapp.blockedNotice',
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining('A sessão do WhatsApp caiu ou está desconectada'),
          findsWidgets,
        );
        expect(find.text('Envio automático desativado'), findsNWidgets(2));
        for (final key in [createdKey, readyKey]) {
          final toggle = tester.widget<Switch>(
            find.descendant(
              of: find.bySemanticsIdentifier('settings.messages.$key.enabled'),
              matching: find.byType(Switch),
            ),
          );
          expect(toggle.onChanged, isNull);
        }
        expect(tester.takeException(), isNull);

        final pendingTemplates =
            Completer<Result<List<NotificationTemplate>>>();
        await pumpMobileSettings(
          tester,
          templates: FakeNotificationTemplateRepository(
            onList: () => pendingTemplates.future,
          ),
          settle: false,
        );
        expect(tester.takeException(), isNull);

        await pumpMobileSettings(
          tester,
          templates: FakeNotificationTemplateRepository(
            listResult: const Err(NetworkFailure()),
          ),
        );
        expect(
          find.text('Não foi possível carregar as mensagens.'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier('settings.messages.retry'),
          findsOneWidget,
        );
        final retryRect = tester.getRect(
          find.bySemanticsIdentifier('settings.messages.retry'),
        );
        expect(retryRect.height, greaterThanOrEqualTo(44));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('mobile mantém toggle, salvar e restaurar templates', (
      tester,
    ) async {
      final current = {
        for (final template in buildNotificationTemplates())
          template.key: template,
      };
      final updates = <NotificationTemplateUpdate>[];
      final repository = FakeNotificationTemplateRepository(
        listResult: Ok(buildNotificationTemplates()),
        onUpdate: (key, update) async {
          updates.add(update);
          final updated = applyNotificationTemplateUpdate(
            current[key]!,
            update,
          );
          current[key] = updated;
          return Ok(updated);
        },
      );
      await pumpMobileSettings(tester, templates: repository);

      final switchFinder = find.descendant(
        of: find.bySemanticsIdentifier('settings.messages.$createdKey.enabled'),
        matching: find.byType(Switch),
      );
      await tester.ensureVisible(switchFinder);
      await tester.pumpAndSettle();
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();
      expect(updates.single.toJson(), {'enabled': false});

      final bodyFinder = find.bySemanticsIdentifier(
        'settings.messages.$createdKey.body',
      );
      await tester.ensureVisible(bodyFinder);
      await tester.pumpAndSettle();
      await tester.enterText(bodyFinder, 'Olá {cliente}, teste mobile!');
      await tester.pump();
      expect(find.text('Olá Maria Silva, teste mobile!'), findsOneWidget);

      final saveFinder = find.bySemanticsIdentifier(
        'settings.messages.$createdKey.save',
      );
      await tester.ensureVisible(saveFinder);
      await tester.pumpAndSettle();
      await tester.tap(saveFinder);
      await tester.pumpAndSettle();
      expect(updates.last.toJson(), {'body': 'Olá {cliente}, teste mobile!'});

      final restoreFinder = find.bySemanticsIdentifier(
        'settings.messages.$createdKey.restore',
      );
      await tester.ensureVisible(restoreFinder);
      await tester.pumpAndSettle();
      await tester.tap(restoreFinder);
      await tester.pumpAndSettle();
      expect(find.text('Substituir pela mensagem padrão?'), findsOneWidget);
      await tester.tap(
        find.bySemanticsIdentifier(
          'settings.messages.$createdKey.restoreDialog.confirm',
        ),
      );
      await tester.pumpAndSettle();
      expect(updates.last.toJson(), {'restoreDefault': true});
      expect(tester.takeException(), isNull);
    });

    testWidgets('teclado viewInsets 300 e fonte 1.3x sem overflow em 390x844', (
      tester,
    ) async {
      await pumpMobileSettings(
        tester,
        textScaler: const TextScaler.linear(1.3),
        keyboardInset: 300,
      );

      expect(
        find.bySemanticsIdentifier('settings.fontScale.card'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('settings.messages.whatsapp.card'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('settings.messages.$createdKey.card'),
        findsOneWidget,
      );
      final bodyFinder = find.bySemanticsIdentifier(
        'settings.messages.$createdKey.body',
      );
      await tester.ensureVisible(bodyFinder);
      await tester.pump();
      await tester.enterText(bodyFinder, 'Olá {cliente}, fonte 1.3x');
      await tester.pump();
      expect(find.text('Olá Maria Silva, fonte 1.3x'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
