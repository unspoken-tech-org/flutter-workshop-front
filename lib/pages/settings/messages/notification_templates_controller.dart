import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template.dart';
import 'package:flutter_workshop_front/models/notification_template/notification_template_update.dart';
import 'package:flutter_workshop_front/pages/settings/messages/notification_template_draft.dart';
import 'package:flutter_workshop_front/repositories/notification_template/notification_template_repository.dart';

typedef NotificationTemplateMutation = ({
  String key,
  NotificationTemplateUpdate update,
});

/// Estado da seção Configurações → Mensagens.
///
/// Carrega os templates, mantém um rascunho editável por chave e publica o
/// resultado das ações em [UiMessage]s exibidas pela página.
class NotificationTemplatesController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  NotificationTemplatesController({
    required NotificationTemplateRepository notificationTemplateRepository,
  }) : _repository = notificationTemplateRepository {
    loadCommand = Command<void, List<NotificationTemplate>>(_load)
      ..addListener(notifyListeners);
    mutateCommand = Command<NotificationTemplateMutation, NotificationTemplate>(
      _mutate,
    )..addListener(notifyListeners);
  }

  static const maxBodyLength = NotificationTemplate.maxBodyLength;

  final NotificationTemplateRepository _repository;

  late final Command<void, List<NotificationTemplate>> loadCommand;
  late final Command<NotificationTemplateMutation, NotificationTemplate>
  mutateCommand;

  final List<NotificationTemplateDraft> _drafts = [];

  /// Chave do card com uma alteração em andamento, para a UI mostrar progresso
  /// no botão certo.
  String? activeKey;

  List<NotificationTemplateDraft> get drafts => List.unmodifiable(_drafts);

  bool get isLoading => loadCommand.running && _drafts.isEmpty;

  bool get hasLoadError => loadCommand.error != null && _drafts.isEmpty;

  bool get isMutating => mutateCommand.running;

  bool isWorkingOn(String key) => mutateCommand.running && activeKey == key;

  NotificationTemplateDraft? draftFor(String key) {
    for (final draft in _drafts) {
      if (draft.key == key) return draft;
    }
    return null;
  }

  Future<void> load() => loadCommand.execute(null);

  /// Reexecuta o carregamento depois de uma falha.
  Future<void> retry() => load();

  Future<Result<List<NotificationTemplate>>> _load(void _) async {
    final result = await _repository.list();
    switch (result) {
      case Ok(:final value):
        final sorted = [...value]
          ..sort((a, b) {
            final byKey = a.sortOrder.compareTo(b.sortOrder);
            return byKey != 0 ? byKey : a.key.compareTo(b.key);
          });
        _drafts
          ..clear()
          ..addAll(sorted.map(NotificationTemplateDraft.new));
        notifyListeners();
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível carregar as mensagens.');
    }
    return result;
  }

  /// Atualiza o rascunho a cada tecla digitada (prévia ao vivo).
  void updateBody(String key, String body) {
    final draft = draftFor(key);
    if (draft == null || draft.body == body) return;
    draft.body = body;
    notifyListeners();
  }

  /// Salva o texto editado. O `enabled` é persistido no próprio toggle.
  Future<bool> saveBody(String key) async {
    final draft = draftFor(key);
    if (draft == null) return false;

    final body = draft.body.trim();
    if (body.isEmpty) {
      emitError('A mensagem não pode ficar vazia.');
      return false;
    }
    if (body.length > maxBodyLength) {
      emitError('A mensagem deve ter no máximo $maxBodyLength caracteres.');
      return false;
    }
    if (body == draft.template.body.trim()) return false;

    if (draft.body != body) {
      draft.body = body;
      notifyListeners();
    }

    return _runMutation(
      key,
      NotificationTemplateUpdate(body: body),
      successMessage: 'Mensagem salva.',
      failureMessage: 'Não foi possível salvar a mensagem.',
    );
  }

  /// Liga/desliga o envio automático, com atualização otimista do switch.
  Future<bool> setEnabled(String key, bool enabled) async {
    final draft = draftFor(key);
    if (draft == null || draft.enabled == enabled) return false;

    final previous = draft.enabled;
    draft.enabled = enabled;
    notifyListeners();

    final ok = await _runMutation(
      key,
      NotificationTemplateUpdate(enabled: enabled),
      successMessage: enabled
          ? 'Envio automático ativado.'
          : 'Envio automático desativado.',
      failureMessage: 'Não foi possível alterar o envio automático.',
    );

    if (!ok && draft.enabled == enabled) {
      draft.enabled = previous;
      notifyListeners();
    }
    return ok;
  }

  /// Restaura o texto padrão, mantendo o estado do envio automático.
  Future<bool> restoreDefault(String key) async {
    final draft = draftFor(key);
    if (draft == null) return false;

    return _runMutation(
      key,
      const NotificationTemplateUpdate.restoreDefault(),
      successMessage: 'Mensagem restaurada para o padrão.',
      failureMessage: 'Não foi possível restaurar a mensagem padrão.',
    );
  }

  Future<bool> _runMutation(
    String key,
    NotificationTemplateUpdate update, {
    required String successMessage,
    required String failureMessage,
  }) async {
    if (mutateCommand.running) return false;

    activeKey = key;
    notifyListeners();

    final result = await mutateCommand.execute((key: key, update: update));

    activeKey = null;
    notifyListeners();

    if (result == null) return false;

    switch (result) {
      case Ok():
        emitSuccess(successMessage);
        return true;
      case Err(:final failure):
        emitFailure(failure, failureMessage);
        return false;
    }
  }

  Future<Result<NotificationTemplate>> _mutate(
    NotificationTemplateMutation request,
  ) async {
    final result = await _repository.update(request.key, request.update);
    if (result case Ok(:final value)) {
      draftFor(request.key)?.apply(value);
    }
    return result;
  }

  @override
  void dispose() {
    loadCommand.dispose();
    mutateCommand.dispose();
    super.dispose();
  }
}
