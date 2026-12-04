import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_update.dart';
import 'package:flutter_workshop_front/pages/settings/messages/notification_templates_controller.dart';

import '../../../support/fakes/fake_notification_template_repository.dart';
import '../../../support/fixtures/notification_template_fixture.dart';
import '../../../support/ui_message_recorder.dart';

void main() {
  const createdKey = 'SERVICE_ORDER_CREATED';
  const readyKey = 'SERVICE_ORDER_READY';

  NotificationTemplatesController buildController(
    FakeNotificationTemplateRepository repository,
  ) {
    return NotificationTemplatesController(
      notificationTemplateRepository: repository,
    );
  }

  FakeNotificationTemplateRepository repositoryApplyingUpdates(
    List<NotificationTemplate> templates, {
    List<NotificationTemplateUpdate>? recorded,
  }) {
    return FakeNotificationTemplateRepository(
      listResult: Ok(templates),
      onUpdate: (key, update) async {
        recorded?.add(update);
        final current = templates.firstWhere((template) => template.key == key);
        return Ok(applyNotificationTemplateUpdate(current, update));
      },
    );
  }

  group('load', () {
    test('carrega os templates na ordem de apresentação', () async {
      final templates = buildNotificationTemplates();
      final repository = FakeNotificationTemplateRepository(
        listResult: Ok([templates[1], templates[0]]),
      );
      final controller = buildController(repository);
      final messages = recordMessages(controller);

      await controller.load();

      expect(controller.isLoading, isFalse);
      expect(controller.hasLoadError, isFalse);
      expect(controller.drafts.map((draft) => draft.key), [
        createdKey,
        readyKey,
      ]);
      expect(controller.drafts.first.title, 'Nova OS criada');
      expect(controller.drafts.last.title, 'Aparelho pronto');
      expect(messages, isEmpty);
    });

    test('falha publica a mensagem e sinaliza erro de carregamento', () async {
      final controller = buildController(
        FakeNotificationTemplateRepository(
          listResult: const Err(NetworkFailure()),
        ),
      );
      final messages = recordMessages(controller);

      await controller.load();

      expect(controller.hasLoadError, isTrue);
      expect(controller.drafts, isEmpty);
      expect(messages, [isUiError('Não foi possível carregar as mensagens.')]);
    });
  });

  group('saveBody', () {
    test('envia o texto sem espaços nas pontas e aplica a resposta', () async {
      final templates = buildNotificationTemplates();
      final updates = <NotificationTemplateUpdate>[];
      final controller = buildController(
        repositoryApplyingUpdates(templates, recorded: updates),
      );
      await controller.load();
      final messages = recordMessages(controller);

      controller.updateBody(createdKey, '  Olá {cliente}!  ');
      expect(controller.draftFor(createdKey)!.isBodyDirty, isTrue);

      expect(await controller.saveBody(createdKey), isTrue);

      expect(updates, hasLength(1));
      expect(updates.single.toJson(), {'body': 'Olá {cliente}!'});
      final draft = controller.draftFor(createdKey)!;
      expect(draft.body, 'Olá {cliente}!');
      expect(draft.isBodyDirty, isFalse);
      expect(messages, [isUiSuccess('Mensagem salva.')]);
    });

    test(
      'envia a string com placeholders exatamente como foi carregada',
      () async {
        final template = buildNotificationTemplate(body: 'Texto antigo');
        final updates = <NotificationTemplateUpdate>[];
        final controller = buildController(
          repositoryApplyingUpdates([template], recorded: updates),
        );
        await controller.load();

        controller.updateBody(createdKey, serviceOrderCreatedBody);

        expect(await controller.saveBody(createdKey), isTrue);
        expect(updates.single.toJson(), {'body': serviceOrderCreatedBody});
      },
    );

    test('recusa texto vazio sem chamar a API', () async {
      final updates = <NotificationTemplateUpdate>[];
      final controller = buildController(
        repositoryApplyingUpdates(
          buildNotificationTemplates(),
          recorded: updates,
        ),
      );
      await controller.load();
      final messages = recordMessages(controller);

      controller.updateBody(createdKey, '   ');

      expect(await controller.saveBody(createdKey), isFalse);
      expect(updates, isEmpty);
      expect(messages, [isUiError('A mensagem não pode ficar vazia.')]);
    });

    test('não chama a API quando o texto não mudou', () async {
      final updates = <NotificationTemplateUpdate>[];
      final controller = buildController(
        repositoryApplyingUpdates(
          buildNotificationTemplates(),
          recorded: updates,
        ),
      );
      await controller.load();

      expect(await controller.saveBody(createdKey), isFalse);
      expect(updates, isEmpty);
    });

    test('ignora um segundo salvamento enquanto o primeiro roda', () async {
      final pending = Completer<Result<NotificationTemplate>>();
      final repository = FakeNotificationTemplateRepository(
        listResult: Ok(buildNotificationTemplates()),
        onUpdate: (_, _) => pending.future,
      );
      final controller = buildController(repository);
      await controller.load();
      controller.updateBody(createdKey, 'Texto novo');

      final first = controller.saveBody(createdKey);
      expect(controller.isWorkingOn(createdKey), isTrue);
      expect(await controller.saveBody(createdKey), isFalse);

      pending.complete(
        Ok(
          applyNotificationTemplateUpdate(
            buildNotificationTemplates().first,
            const NotificationTemplateUpdate(body: 'Texto novo'),
          ),
        ),
      );
      expect(await first, isTrue);
      expect(repository.updates, hasLength(1));
    });
  });

  group('setEnabled', () {
    test('persiste o toggle e publica sucesso', () async {
      final templates = buildNotificationTemplates();
      final updates = <NotificationTemplateUpdate>[];
      final controller = buildController(
        repositoryApplyingUpdates(templates, recorded: updates),
      );
      await controller.load();
      final messages = recordMessages(controller);

      expect(await controller.setEnabled(createdKey, false), isTrue);

      expect(updates.single.toJson(), {'enabled': false});
      expect(controller.draftFor(createdKey)!.enabled, isFalse);
      expect(messages, [isUiSuccess('Envio automático desativado.')]);
    });

    test('aplica o toggle na hora e reverte quando a API falha', () async {
      final pending = Completer<Result<NotificationTemplate>>();
      final controller = buildController(
        FakeNotificationTemplateRepository(
          listResult: Ok(buildNotificationTemplates()),
          onUpdate: (_, _) => pending.future,
        ),
      );
      await controller.load();
      final messages = recordMessages(controller);

      final future = controller.setEnabled(createdKey, false);
      expect(controller.draftFor(createdKey)!.enabled, isFalse);

      pending.complete(const Err(NetworkFailure()));

      expect(await future, isFalse);
      expect(controller.draftFor(createdKey)!.enabled, isTrue);
      expect(messages, [
        isUiError('Não foi possível alterar o envio automático.'),
      ]);
    });
  });

  group('restoreDefault', () {
    test('envia restoreDefault e volta ao texto padrão', () async {
      final template = buildNotificationTemplate(body: 'Texto personalizado');
      final updates = <NotificationTemplateUpdate>[];
      final controller = buildController(
        repositoryApplyingUpdates([template], recorded: updates),
      );
      await controller.load();
      final messages = recordMessages(controller);

      expect(await controller.restoreDefault(createdKey), isTrue);

      expect(updates.single.toJson(), {'restoreDefault': true});
      expect(controller.draftFor(createdKey)!.body, template.defaultBody);
      expect(controller.draftFor(createdKey)!.isBodyDirty, isFalse);
      expect(messages, [isUiSuccess('Mensagem restaurada para o padrão.')]);
    });

    test('falha mantém o texto digitado e publica erro', () async {
      final controller = buildController(
        FakeNotificationTemplateRepository(
          listResult: Ok(buildNotificationTemplates()),
          onUpdate: (_, _) async => const Err(NetworkFailure()),
        ),
      );
      await controller.load();
      controller.updateBody(createdKey, 'Texto digitado');
      final messages = recordMessages(controller);

      expect(await controller.restoreDefault(createdKey), isFalse);

      expect(controller.draftFor(createdKey)!.body, 'Texto digitado');
      expect(messages, [
        isUiError('Não foi possível restaurar a mensagem padrão.'),
      ]);
    });
  });
}
