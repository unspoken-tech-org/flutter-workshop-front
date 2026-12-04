import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_qr_code.dart';
import 'package:flutter_workshop_front/models/whatsapp/whatsapp_session.dart';
import 'package:flutter_workshop_front/repositories/whatsapp/whatsapp_session_repository.dart';

/// Estado da conexão do WhatsApp exibida em Configurações → Mensagens.
///
/// O polling do QR Code só roda enquanto o modal de pareamento está aberto
/// ([startPolling]/[stopPolling]); os toggles de envio automático dependem de
/// [canEnableTemplates], que só é verdadeiro com a sessão conectada.
class WhatsAppConnectionController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  WhatsAppConnectionController({
    required WhatsAppSessionRepository repository,
    this.pollInterval = const Duration(seconds: 3),
  }) : _repository = repository {
    loadCommand = Command<void, WhatsAppSession>(_load)
      ..addListener(notifyListeners);
    startCommand = Command<void, WhatsAppSession>(_start)
      ..addListener(notifyListeners);
    refreshCommand = Command<void, WhatsAppSession>(_refresh)
      ..addListener(notifyListeners);
    qrCodeCommand = Command<void, WhatsAppQrCode>(_fetchQrCode)
      ..addListener(notifyListeners);
    logoutCommand = Command<void, WhatsAppSession>(_logout)
      ..addListener(notifyListeners);
  }

  final WhatsAppSessionRepository _repository;

  /// Intervalo de atualização do QR Code enquanto o modal está aberto.
  final Duration pollInterval;

  late final Command<void, WhatsAppSession> loadCommand;
  late final Command<void, WhatsAppSession> startCommand;
  late final Command<void, WhatsAppSession> refreshCommand;
  late final Command<void, WhatsAppQrCode> qrCodeCommand;
  late final Command<void, WhatsAppSession> logoutCommand;

  WhatsAppSession? _session;
  WhatsAppQrCode? _qrCode;
  Timer? _pollTimer;
  AppFailure? _pollError;

  WhatsAppSession? get session => _session;

  /// Última falha do polling (status ou QR Code); limpa no próximo sucesso.
  AppFailure? get pollError => _pollError;

  WhatsAppQrCode? get qrCode => _qrCode;

  bool get isLoading => loadCommand.running && _session == null;

  bool get hasLoadError => loadCommand.error != null && _session == null;

  bool get isConnected => _session?.connected ?? false;

  bool get isDisabled => _session?.isDisabled ?? false;

  bool get isUnavailable => _session?.isUnavailable ?? false;

  bool get isWaitingForQrCode => _session?.isWaitingForQrCode ?? false;

  bool get isFailed => _session?.isFailed ?? false;

  bool get isSessionDown => _session?.isSessionDown ?? false;

  bool get isStarting => startCommand.running;

  bool get isDisconnecting => logoutCommand.running;

  bool get isRefreshing => refreshCommand.running || qrCodeCommand.running;

  bool get isPolling => _pollTimer != null;

  /// Os toggles de envio automático só funcionam com o WhatsApp conectado.
  bool get canEnableTemplates => isConnected;

  /// Aviso exibido acima dos templates enquanto os toggles estão bloqueados.
  String? get templatesDisabledNotice {
    if (canEnableTemplates) return null;
    final current = _session;
    if (current == null) {
      return hasLoadError
          ? 'Não foi possível verificar a conexão do WhatsApp. Os toggles '
                'de envio automático ficam bloqueados até a verificação.'
          : 'Verificando a conexão do WhatsApp...';
    }
    if (current.isDisabled) {
      return 'O envio automático de WhatsApp está desabilitado neste '
          'ambiente. Os toggles ficam bloqueados até a conexão ser '
          'habilitada.';
    }
    if (current.isUnavailable) {
      return 'Não foi possível consultar o serviço de WhatsApp. Os toggles '
          'de envio automático ficam bloqueados até a conexão ser '
          'restabelecida.';
    }
    if (current.isSessionDown) {
      return 'A sessão do WhatsApp caiu ou está desconectada. Reconecte para '
          'liberar os toggles de envio automático.';
    }
    if (current.isWaitingForQrCode) {
      return 'Escaneie o QR Code e conecte o WhatsApp para liberar os '
          'toggles de envio automático.';
    }
    if (current.isStarting) {
      return 'O WhatsApp está conectando. Os toggles de envio automático '
          'são liberados quando a conexão terminar.';
    }
    return 'Conecte o WhatsApp para liberar os toggles de envio automático '
        'das mensagens.';
  }

  Future<void> load() => loadCommand.execute(null);

  /// Inicia (ou cria) a sessão no provedor e atualiza o estado exibido.
  Future<bool> connect() async {
    _qrCode = null;
    _pollError = null;
    notifyListeners();
    final result = await startCommand.execute(null);
    if (result == null) return false;
    switch (result) {
      case Ok(:final value):
        _applySession(value);
        return true;
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível conectar o WhatsApp.');
        return false;
    }
  }

  /// Desconecta o número (logout) e deixa a sessão parada.
  Future<bool> disconnect() async {
    final result = await logoutCommand.execute(null);
    if (result == null) return false;
    switch (result) {
      case Ok():
        return true;
      case Err(:final failure):
        emitFailure(failure, 'Não foi possível desconectar o WhatsApp.');
        return false;
    }
  }

  Future<void> refresh() async {
    await refreshCommand.execute(null);
  }

  Future<void> refreshQrCode() async {
    await qrCodeCommand.execute(null);
  }

  /// Começa a atualizar status e QR Code enquanto o modal está aberto.
  void startPolling() {
    if (_pollTimer != null) return;
    _pollTimer = Timer.periodic(pollInterval, (_) => unawaited(_poll()));
    // Fora do build do modal: o primeiro poll notifica os listeners.
    scheduleMicrotask(() => unawaited(_poll()));
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _poll() async {
    if (_pollTimer == null) return;
    final result = await refreshCommand.execute(null);
    if (result == null) return;
    switch (result) {
      case Err(:final failure):
        _setPollError(failure);
        return;
      case Ok(:final value):
        if (value.connected || !value.isWaitingForQrCode) {
          _setPollError(null);
          return;
        }
    }
    if (_pollTimer == null) return;
    final qrResult = await qrCodeCommand.execute(null);
    if (qrResult == null) return;
    switch (qrResult) {
      case Err(:final failure):
        _setPollError(failure);
      case Ok():
        _setPollError(null);
    }
  }

  void _setPollError(AppFailure? failure) {
    if (identical(_pollError, failure)) return;
    _pollError = failure;
    notifyListeners();
  }

  /// Tenta novamente após falha no polling, reiniciando o ciclo.
  Future<void> retryPoll() async {
    _pollError = null;
    notifyListeners();
    if (_pollTimer == null) {
      startPolling();
    } else {
      await _poll();
    }
  }

  Future<Result<WhatsAppSession>> _load(void _) async {
    final result = await _repository.status();
    switch (result) {
      case Ok(:final value):
        _applySession(value);
      case Err(:final failure):
        emitFailure(
          failure,
          'Não foi possível consultar a conexão do WhatsApp.',
        );
    }
    return result;
  }

  Future<Result<WhatsAppSession>> _start(void _) => _repository.start();

  Future<Result<WhatsAppSession>> _refresh(void _) async {
    final result = await _repository.status();
    if (result case Ok(:final value)) {
      _applySession(value);
    }
    return result;
  }

  Future<Result<WhatsAppQrCode>> _fetchQrCode(void _) async {
    final result = await _repository.qrCode();
    if (result case Ok(:final value)) {
      _qrCode = value;
      notifyListeners();
    }
    return result;
  }

  Future<Result<WhatsAppSession>> _logout(void _) async {
    final result = await _repository.logout();
    if (result case Ok(:final value)) {
      _qrCode = null;
      _applySession(value, notifyConnected: false);
      stopPolling();
      emitSuccess('WhatsApp desconectado.');
    }
    return result;
  }

  void _applySession(WhatsAppSession value, {bool notifyConnected = true}) {
    final wasConnected = _session?.connected ?? false;
    final hadSession = _session != null;
    final wasPolling = _pollTimer != null;
    _session = value;
    if (value.connected) {
      _qrCode = null;
      stopPolling();
      if (notifyConnected && hadSession && !wasConnected && wasPolling) {
        emitSuccess('WhatsApp conectado!');
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    stopPolling();
    loadCommand.dispose();
    startCommand.dispose();
    refreshCommand.dispose();
    qrCodeCommand.dispose();
    logoutCommand.dispose();
    super.dispose();
  }
}
