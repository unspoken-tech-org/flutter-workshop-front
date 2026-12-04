import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_placeholder.dart';
import 'package:flutter_workshop_front/pages/settings/messages/notification_template_draft.dart';
import 'package:flutter_workshop_front/pages/settings/messages/widgets/notification_template_card.dart';
import 'package:flutter_workshop_front/widgets/form_fields/notification_template_field.dart';

import '../../../../support/fixtures/notification_template_fixture.dart';
import '../../../../support/widget_test_harness.dart';

void main() {
  _works20Tests();

  const cardKey = 'SERVICE_ORDER_CREATED';
  const prefix = 'settings.messages.$cardKey';

  Widget buildCard({
    NotificationTemplateDraft? draft,
    bool isMutating = false,
    bool isWorking = false,
    bool switchesEnabled = true,
    ValueChanged<String>? onBodyChanged,
    ValueChanged<bool>? onEnabledChanged,
    VoidCallback? onRestoreDefault,
    VoidCallback? onSave,
  }) {
    final effectiveDraft =
        draft ?? NotificationTemplateDraft(buildNotificationTemplate());
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: NotificationTemplateCard(
            draft: effectiveDraft,
            isMutating: isMutating,
            isWorking: isWorking,
            switchesEnabled: switchesEnabled,
            onBodyChanged: onBodyChanged ?? (_) {},
            onEnabledChanged: onEnabledChanged ?? (_) {},
            onRestoreDefault: onRestoreDefault ?? () {},
            onSave: onSave ?? () {},
          ),
        ),
      ),
    );
  }

  testWidgets(
    'expõe card, toggle, campo, chips, prévia e ações com semântica',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1200, 1600));
      await tester.pumpWidget(buildCard());

      expect(find.text('Nova OS criada'), findsOneWidget);
      expect(find.text('Envio automático ativo'), findsOneWidget);
      expect(find.bySemanticsIdentifier('$prefix.card'), findsOneWidget);
      expect(find.bySemanticsIdentifier('$prefix.enabled'), findsOneWidget);
      expect(find.bySemanticsIdentifier('$prefix.body'), findsOneWidget);
      expect(find.bySemanticsIdentifier('$prefix.preview'), findsOneWidget);
      expect(find.bySemanticsIdentifier('$prefix.restore'), findsOneWidget);
      expect(find.bySemanticsIdentifier('$prefix.save'), findsOneWidget);

      for (final placeholder in NotificationPlaceholder.values) {
        expect(
          find.bySemanticsIdentifier('$prefix.placeholder.${placeholder.key}'),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets('prévia é atualizada ao vivo com os dados de exemplo', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 1600));
    final draft = NotificationTemplateDraft(
      buildNotificationTemplate(key: cardKey, body: ''),
    );
    void onBodyChanged(String body) => draft.body = body;

    await tester.pumpWidget(
      buildCard(draft: draft, onBodyChanged: onBodyChanged),
    );

    expect(find.text('Digite a mensagem para ver a prévia.'), findsOneWidget);

    await tester.enterText(
      find.bySemanticsIdentifier('$prefix.body'),
      'Olá {cliente}, a OS #{os} do {aparelho} ficou em {valor}.',
    );
    // Em produção o controller pai notifica e reconstrói o card; aqui,
    // re-pump simula essa reconstrução mantendo o mesmo rascunho.
    await tester.pumpWidget(
      buildCard(draft: draft, onBodyChanged: onBodyChanged),
    );
    await tester.pump();

    expect(
      find.text(
        'Olá Maria Silva, a OS #1042 do Micro-ondas Brastemp ficou em '
        'R\$ 180,00.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('chip insere o placeholder no cursor e reposiciona o texto', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 1600));
    final draft = NotificationTemplateDraft(
      buildNotificationTemplate(key: cardKey, body: 'Olá  mundo'),
    );

    await tester.pumpWidget(
      buildCard(draft: draft, onBodyChanged: (body) => draft.body = body),
    );
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    final controller = editable.controller as NotificationTemplateController;
    // Com o cursor no meio do texto (campo focado), o chip da barra entra
    // exatamente ali.
    await tester.showKeyboard(find.byType(EditableText));
    controller.templateSelection = const TextSelection.collapsed(offset: 4);
    await tester.pump();

    await tester.tap(
      find.bySemanticsIdentifier('$prefix.placeholder.aparelho'),
    );
    await tester.pump();

    expect(controller.templateText, 'Olá {aparelho} mundo');
    expect(draft.body, 'Olá {aparelho} mundo');
    expect(
      controller.templateSelection,
      const TextSelection.collapsed(offset: 14),
    );
    // As áreas do × dos chips assentam no frame seguinte ao layout.
    await tester.pump();
    expect(
      find.bySemanticsIdentifier('$prefix.body.chip.0.aparelho'),
      findsOneWidget,
    );
  });

  testWidgets(
    'carrega o template com chips inline e serializa a mesma string',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1200, 1600));
      final draft = NotificationTemplateDraft(
        buildNotificationTemplate(key: cardKey, body: serviceOrderCreatedBody),
      );

      await tester.pumpWidget(
        buildCard(draft: draft, onBodyChanged: (body) => draft.body = body),
      );

      final editable = tester.widget<EditableText>(find.byType(EditableText));
      final controller = editable.controller as NotificationTemplateController;

      // Carregar o template existente mantém a string da API e desenha chips.
      expect(controller.templateText, serviceOrderCreatedBody);
      final span = controller.buildTextSpan(
        context: tester.element(find.byType(NotificationTemplateCard)),
        withComposing: false,
      );
      final chips = <String>[];
      span.visitChildren((child) {
        if (child is WidgetSpan) {
          chips.add(
            (child.child as NotificationPlaceholderChip).placeholder.key,
          );
        }
        return true;
      });
      expect(chips, ['cliente', 'aparelho', 'os']);
      expect(span.toPlainText(), controller.text);
      await tester.pump();
      for (final (i, key) in chips.indexed) {
        expect(
          find.bySemanticsIdentifier('$prefix.body.chip.$i.$key'),
          findsOneWidget,
        );
      }

      // Editar e desfazer pelo próprio editor devolve exatamente a string
      // carregada — nada de chaves/espaços extras no caminho de salvamento.
      await tester.showKeyboard(
        find.descendant(
          of: find.bySemanticsIdentifier('$prefix.body'),
          matching: find.byType(EditableText),
        ),
      );
      controller.templateSelection = const TextSelection.collapsed(
        offset: serviceOrderCreatedBody.length,
      );
      await tester.pump();

      await tester.tap(find.bySemanticsIdentifier('$prefix.placeholder.valor'));
      await tester.pump();
      expect(controller.templateText, '$serviceOrderCreatedBody{valor}');
      expect(draft.body, '$serviceOrderCreatedBody{valor}');

      controller.templateSelection = TextSelection.collapsed(
        offset: controller.templateText.length,
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      expect(controller.templateText, serviceOrderCreatedBody);
      expect(draft.body, serviceOrderCreatedBody);
      expect(draft.isBodyDirty, isFalse);

      final save = tester.widget<FilledButton>(
        find.descendant(
          of: find.bySemanticsIdentifier('$prefix.save'),
          matching: find.byType(FilledButton),
        ),
      );
      expect(save.onPressed, isNull);
    },
  );

  testWidgets('sem foco, o chip adiciona o placeholder ao final', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 1600));
    final draft = NotificationTemplateDraft(
      buildNotificationTemplate(key: cardKey, body: 'Olá'),
    );

    await tester.pumpWidget(buildCard(draft: draft));

    await tester.tap(find.bySemanticsIdentifier('$prefix.placeholder.cliente'));
    await tester.pump();

    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(
      (editable.controller as NotificationTemplateController).templateText,
      'Olá{cliente}',
    );
  });

  testWidgets('toggle e ações disparam os callbacks', (tester) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 1600));
    final draft = NotificationTemplateDraft(buildNotificationTemplate());
    draft.body = 'Texto personalizado';

    bool? enabled;
    var saveCalls = 0;
    var restoreCalls = 0;

    await tester.pumpWidget(
      buildCard(
        draft: draft,
        onEnabledChanged: (value) => enabled = value,
        onSave: () => saveCalls++,
        onRestoreDefault: () => restoreCalls++,
      ),
    );

    await tester.tap(
      find.descendant(
        of: find.bySemanticsIdentifier('$prefix.enabled'),
        matching: find.byType(Switch),
      ),
    );
    await tester.pump();
    expect(enabled, isFalse);

    await tester.tap(find.bySemanticsIdentifier('$prefix.restore'));
    await tester.pumpAndSettle();
    expect(find.text('Substituir pela mensagem padrão?'), findsOneWidget);
    expect(restoreCalls, 0);

    await tester.tap(
      find.bySemanticsIdentifier('$prefix.restoreDialog.confirm'),
    );
    await tester.pumpAndSettle();
    expect(restoreCalls, 1);

    await tester.tap(find.bySemanticsIdentifier('$prefix.save'));
    await tester.pump();
    expect(saveCalls, 1);
  });

  testWidgets(
    'Restaurar padrão fica desabilitado quando o texto já é o padrão',
    (tester) async {
      configureDesktopTestViewport(tester, size: const Size(1200, 1600));
      await tester.pumpWidget(buildCard());

      final restore = tester.widget<OutlinedButton>(
        find.descendant(
          of: find.bySemanticsIdentifier('$prefix.restore'),
          matching: find.byType(OutlinedButton),
        ),
      );

      expect(restore.onPressed, isNull);
    },
  );

  testWidgets('cancelar a confirmação não restaura o texto padrão', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 1600));
    final draft = NotificationTemplateDraft(buildNotificationTemplate());
    draft.body = 'Texto personalizado';
    var restoreCalls = 0;

    await tester.pumpWidget(
      buildCard(draft: draft, onRestoreDefault: () => restoreCalls++),
    );

    await tester.tap(find.bySemanticsIdentifier('$prefix.restore'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.bySemanticsIdentifier('$prefix.restoreDialog.cancel'),
    );
    await tester.pumpAndSettle();

    expect(restoreCalls, 0);
    expect(find.text('Substituir pela mensagem padrão?'), findsNothing);
  });

  testWidgets('salvar fica desabilitado enquanto não há alteração', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 1600));
    await tester.pumpWidget(buildCard());

    final save = tester.widget<FilledButton>(
      find.descendant(
        of: find.bySemanticsIdentifier('$prefix.save'),
        matching: find.byType(FilledButton),
      ),
    );

    expect(save.onPressed, isNull);
  });

  testWidgets('template inativo não pode ser ligado sem o WhatsApp', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 1600));
    await tester.pumpWidget(
      buildCard(
        switchesEnabled: false,
        draft: NotificationTemplateDraft(
          buildNotificationTemplate(enabled: false),
        ),
      ),
    );

    final toggle = tester.widget<Switch>(
      find.descendant(
        of: find.bySemanticsIdentifier('$prefix.enabled'),
        matching: find.byType(Switch),
      ),
    );

    expect(toggle.onChanged, isNull);
  });

  testWidgets('template ativo pode ser desligado sem o WhatsApp conectado', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 1600));
    bool? changed;
    await tester.pumpWidget(
      buildCard(
        switchesEnabled: false,
        draft: NotificationTemplateDraft(
          buildNotificationTemplate(enabled: true),
        ),
        onEnabledChanged: (value) => changed = value,
      ),
    );

    await tester.tap(
      find.descendant(
        of: find.bySemanticsIdentifier('$prefix.enabled'),
        matching: find.byType(Switch),
      ),
    );
    await tester.pump();

    expect(changed, isFalse);
  });
}

void _works20Tests() {
  testWidgets('WORKS-20: variáveis abaixo do campo e badge de status', (
    tester,
  ) async {
    configureDesktopTestViewport(tester, size: const Size(1200, 1600));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: NotificationTemplateCard(
              draft: NotificationTemplateDraft(
                buildNotificationTemplate(key: 'SERVICE_ORDER_READY'),
              ),
              isMutating: false,
              isWorking: false,
              onBodyChanged: (_) {},
              onEnabledChanged: (_) {},
              onRestoreDefault: () {},
              onSave: () {},
            ),
          ),
        ),
      ),
    );

    const prefix = 'settings.messages.SERVICE_ORDER_READY';
    final chipY = tester
        .getTopLeft(find.bySemanticsIdentifier('$prefix.placeholder.cliente'))
        .dy;
    final bodyBottom = tester
        .getBottomLeft(find.bySemanticsIdentifier('$prefix.body'))
        .dy;
    expect(chipY, greaterThan(bodyBottom));
    expect(find.bySemanticsIdentifier('$prefix.statusBadge'), findsOneWidget);
    expect(find.text('Pronto'), findsOneWidget);
  });
}
