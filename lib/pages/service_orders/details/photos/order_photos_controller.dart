import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/photo_failure.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';

/// Estado da seção Fotos da OS, comum ao desktop e ao mobile.
///
/// - [loadCommand] carrega a lista; com a seção visível ([setVisible]) ela é
///   relida a cada [pollInterval] com `If-None-Match` (`304` mantém a lista).
/// - Quando alguma URL assinada vence em menos de [urlRefreshMargin], a
///   releitura vai sem `If-None-Match`, para receber URLs novas.
/// - Releitura e exclusão não competem: um tique com leitura ou exclusão em
///   andamento é ignorado, e uma leitura iniciada antes de uma exclusão
///   concluída é descartada e refeita (vence sempre a leitura mais nova).
/// - Falha de releitura mantém a lista atual na tela; sem lista, a UI mostra
///   o erro com "Tentar de novo".
class OrderPhotosController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  OrderPhotosController({
    required this.orderId,
    required ServiceOrderPhotoRepository repository,
    required DateTime Function() clock,
    this.pollInterval = const Duration(seconds: 10),
    this.urlRefreshMargin = const Duration(minutes: 5),
  }) : _repository = repository,
       _clock = clock {
    loadCommand = Command<({bool conditional, bool silent}), void>(_fetch)
      ..addListener(notifyListeners);
    deleteCommand = Command<({int photoId, int technicianId}), void>(_delete)
      ..addListener(notifyListeners);
  }

  final int orderId;
  final Duration pollInterval;
  final Duration urlRefreshMargin;
  final ServiceOrderPhotoRepository _repository;
  final DateTime Function() _clock;

  /// `conditional`: com `If-None-Match`; `silent`: sem aviso global em falha
  /// (só a releitura periódica).
  late final Command<({bool conditional, bool silent}), void> loadCommand;
  late final Command<({int photoId, int technicianId}), void> deleteCommand;

  ServiceOrderPhotoList? _list;
  String? _etag;

  /// Muda quando uma exclusão termina: leituras de antes dela são descartadas.
  int _generation = 0;
  Timer? _timer;
  bool _visible = false;

  /// Releituras automáticas seguidas que falharam: espaçam as próximas
  /// (20 s, 30 s, … até 60 s), por economia de rede.
  int _pollFailures = 0;
  int _ticksToSkip = 0;
  int _imageReloadToken = 0;

  /// Lista atual; `null` enquanto nada foi carregado.
  ServiceOrderPhotoList? get list => _list;

  /// Incrementado após releitura de retorno do segundo plano (ou URLs já
  /// vencidas), para que miniaturas que falharam tentem carregar de novo
  /// mesmo quando a URL assinada continua igual.
  int get imageReloadToken => _imageReloadToken;

  /// Fotos na ordem de exibição (Entrada → Defeito → Pronto).
  List<ServiceOrderPhoto> get photos =>
      _list == null ? const [] : orderPhotosForDisplay(_list!.items);

  List<PhotoDeletion> get deletions => _list?.deletions ?? const [];

  /// Fotos confirmadas mais os envios do celular em andamento ou com falha
  /// ([setPendingUploads]): os dois contam no limite.
  int get count => (_list?.count ?? 0) + _pendingUploads;
  int _pendingUploads = 0;
  int get max => _list?.max ?? 8;
  bool get isFull => _list != null && count >= max;

  /// Primeiro carregamento em andamento (shimmer).
  bool get isLoading => _list == null && loadCommand.running;

  /// Falha sem lista para mostrar (erro com "Tentar de novo").
  AppFailure? get loadFailure => _list == null ? loadCommand.error : null;

  bool get isPolling => _timer != null;

  /// Carrega a lista (primeira vez ou "Tentar de novo").
  Future<void> load() async {
    final result = await loadCommand.execute((
      conditional: true,
      silent: false,
    ));
    if (result is Ok) _resetBackoff();
  }

  void _resetBackoff() {
    _pollFailures = 0;
    _ticksToSkip = 0;
  }

  /// Liga a releitura periódica com a seção visível e a desliga ao sair.
  /// Se alguma URL já estiver vencida ao voltar a ficar visível, relê na hora.
  void setVisible(bool visible) {
    if (isDisposed || visible == _visible) return;
    _visible = visible;
    if (visible) {
      _timer = Timer.periodic(pollInterval, (_) => _tick());
      if (_list != null &&
          _urlsExpired &&
          !loadCommand.running &&
          !deleteCommand.running) {
        _resetBackoff();
        unawaited(_poll(conditional: false, bumpImageReload: true));
      }
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  /// Chamado quando o app volta do segundo plano com a seção ativa: zera o
  /// espaçamento de falhas, pede URLs frescas sem `If-None-Match` e sinaliza
  /// retentativa para miniaturas que falharam.
  void onAppResumed() {
    if (isDisposed || !_visible || _list == null) return;
    _resetBackoff();
    if (loadCommand.running || deleteCommand.running) return;
    unawaited(_poll(conditional: false, bumpImageReload: true));
  }

  void _tick() {
    if (isDisposed || loadCommand.running || deleteCommand.running) return;
    if (_ticksToSkip > 0) {
      _ticksToSkip--;
      return;
    }
    unawaited(_poll());
  }

  Future<void> _poll({
    bool conditional = true,
    bool bumpImageReload = false,
  }) async {
    final result = await loadCommand.execute((
      conditional: conditional,
      silent: true,
    ));
    if (isDisposed) return;
    switch (result) {
      case Err():
        _pollFailures++;
        _ticksToSkip = _pollFailures.clamp(0, 5);
      case Ok():
        _resetBackoff();
        if (bumpImageReload) {
          _imageReloadToken++;
          notifyListeners();
        }
      case null:
        break;
    }
  }

  bool get _urlsExpired {
    final now = _clock().toUtc();
    return (_list?.items ?? const <ServiceOrderPhoto>[]).any(
      (p) => !p.urlExpiresAt.isAfter(now),
    );
  }

  bool get _urlsNearExpiry {
    final now = _clock().toUtc();
    return (_list?.items ?? const <ServiceOrderPhoto>[]).any(
      (p) => p.urlExpiresAt.difference(now) < urlRefreshMargin,
    );
  }

  Future<Result<void>> _fetch(({bool conditional, bool silent}) arg) async {
    var useEtag = arg.conditional;
    while (true) {
      final generation = _generation;
      final etag = useEtag && _list != null && !_urlsNearExpiry ? _etag : null;
      final result = await _repository.list(
        orderId,
        etag: etag,
        silent: arg.silent,
      );
      if (isDisposed) return const Ok(null);
      if (generation != _generation) {
        // Uma exclusão terminou durante a leitura: a resposta pode ser velha.
        useEtag = false;
        continue;
      }
      switch (result) {
        case Ok(value: Modified(:final value, :final etag)):
          _list = value;
          _etag = etag;
          return const Ok(null);
        case Ok(value: NotModified(:final etag)):
          _etag = etag ?? _etag;
          return const Ok(null);
        case Err(:final failure):
          return Err(failure);
      }
    }
  }

  /// Envios do celular que ainda ocupam vaga (WORKS-116).
  void setPendingUploads(int value) {
    if (isDisposed || value == _pendingUploads) return;
    _pendingUploads = value;
    notifyListeners();
  }

  /// Mostra a foto que um envio acabou de confirmar e relê a lista.
  void photoUploaded(ServiceOrderPhoto photo) {
    if (isDisposed) return;
    _generation++;
    final current = _list;
    if (current != null && current.items.every((p) => p.id != photo.id)) {
      final items = [...current.items, photo];
      _list = ServiceOrderPhotoList(
        count: items.length,
        max: current.max,
        items: items,
        deletions: current.deletions,
      );
      notifyListeners();
    }
    // Se uma leitura já está em andamento, ela própria é refeita.
    unawaited(loadCommand.execute((conditional: false, silent: true)));
  }

  /// Exclui a foto em nome de [technicianId]; em sucesso relê a lista.
  Future<bool> deletePhoto(int photoId, {required int technicianId}) async {
    final result = await deleteCommand.execute((
      photoId: photoId,
      technicianId: technicianId,
    ));
    return result is Ok;
  }

  Future<Result<void>> _delete(({int photoId, int technicianId}) arg) async {
    final result = await _repository.delete(
      orderId,
      arg.photoId,
      technicianId: arg.technicianId,
    );
    if (isDisposed) return result;
    switch (result) {
      case Ok():
        _generation++;
        final current = _list;
        if (current != null) {
          final items = [
            for (final p in current.items)
              if (p.id != arg.photoId) p,
          ];
          _list = ServiceOrderPhotoList(
            count: items.length,
            max: current.max,
            items: items,
            deletions: current.deletions,
          );
        }
        emitSuccess('Foto excluída.');
        // Se uma leitura já está em andamento, ela própria é refeita.
        unawaited(loadCommand.execute((conditional: false, silent: false)));
      case Err(:final failure):
        if (!failure.shownGlobally) {
          emitError(failure.photoMessageOr('Não foi possível excluir a foto.'));
        }
    }
    return result;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    loadCommand.dispose();
    deleteCommand.dispose();
    super.dispose();
  }
}
