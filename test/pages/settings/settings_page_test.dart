import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/font_scale_controller.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_update.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/pages/settings/settings_page.dart';
import 'package:flutter_workshop_front/repositories/notification_template/notification_template_repository.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ws_drawer/ws_drawer_controller.dart';
import 'package:flutter_workshop_front/widgets/form_fields/notification_template_field.dart';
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
}
