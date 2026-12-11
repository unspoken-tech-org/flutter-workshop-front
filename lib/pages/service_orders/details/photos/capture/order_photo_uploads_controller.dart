import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/ui_message.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_picker.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/photo_failure.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';

/// Etapa de um envio na tela.
enum PhotoUploadStatus {
  /// Comprimindo a foto.
  preparing,

  /// Intenção, PUT da foto e da miniatura, confirmação.
  sending,

  /// Parou com erro: "Tentar de novo" (se [PhotoUpload.canRetry]) ou
  /// descartar.
  failed,

  /// Cancelando a foto pendente no servidor; a vaga só é liberada quando o
  /// `DELETE` dá certo.
  discarding,
}

/// Um envio de foto em andamento ou com falha (os concluídos saem da lista).
class PhotoUpload {
  PhotoUpload._({
    required this.localId,
    required this.number,
    required this.category,
    required this.technicianId,
  });

  /// Identidade do envio no repositório (`Idempotency-Key` por envio).
  final String localId;

  /// Número sequencial do envio na tela (`orderDetails.photos.upload.<n>`).
  final int number;
  final PhotoCategory category;
  final int technicianId;

  PhotoUploadStatus _status = PhotoUploadStatus.preparing;
  double _progress = 0;
  String? _errorMessage;
  bool _canRetry = false;
  CompressedPhoto? _photo;
  PhotoUploadIntent? _intent;

  /// Foto pendente criada pela intenção (cancelada ao descartar).
  int? _photoId;
  bool _mainSent = false;
  bool _thumbnailSent = false;

  PhotoUploadStatus get status => _status;

  /// 0 a 1, durante o envio.
  double get progress => _progress;
  String? get errorMessage => _errorMessage;
  bool get canRetry => _canRetry;

  /// Miniatura já comprimida, para a prévia.
  Uint8List? get thumbnail => _photo?.thumbnail;
}

/// Envios de fotos da OS feitos no celular.
///
/// Fica no detalhe da OS (criado e descartado pela página), e não no
/// acordeão: recolher ou reconstruir a seção não interrompe nem perde um
/// envio. Cada foto segue sozinha: intenção → PUT da foto → PUT da miniatura
/// → confirmação, com o próprio estado e "Tentar de novo".
///
/// - A retentativa usa o mesmo `localId`: a intenção é reaproveitada até
///   `expiresAt` (mesma `Idempotency-Key`); vencida (ou `403` no PUT), a
///   foto pendente antiga é cancelada e uma intenção nova é criada.
/// - Descartar um envio com falha cancela a foto pendente (`DELETE`).
/// - Com a página descartada, envios em andamento terminam sozinhos; os que
///   falham (ou já tinham falhado) cancelam a foto pendente.
class OrderPhotoUploadsController extends ChangeNotifier
    with SafeChangeNotifierMixin, UiMessageSource {
  OrderPhotoUploadsController({
    required this.orderId,
    required ServiceOrderPhotoRepository repository,
    required PhotoCapture capture,
    required DateTime Function() clock,
    required String Function() localIdGenerator,
  }) : _repository = repository,
       _capture = capture,
       _clock = clock,
       _newLocalId = localIdGenerator;

  final int orderId;
  final ServiceOrderPhotoRepository _repository;
  final PhotoCapture _capture;
  final DateTime Function() _clock;
  final String Function() _newLocalId;

  final List<PhotoUpload> _uploads = [];
  final StreamController<ServiceOrderPhoto> _confirmed =
      StreamController<ServiceOrderPhoto>.broadcast(sync: true);
  int _sequence = 0;
  bool _picking = false;
  bool _lostChecked = false;

  static const sendFailedFallback = 'Não foi possível enviar a foto.';
  static const discardFailedFallback =
      'Não foi possível descartar a foto. Tente de novo.';
  static const lostCaptureMessage =
      'O Android fechou o app enquanto a câmera estava aberta e a foto não '
      'foi enviada. Tire a foto de novo.';

  List<PhotoUpload> get uploads => List.unmodifiable(_uploads);

  /// Envios que ocupam (ou podem ocupar) uma vaga no limite de fotos.
  int get pendingCount => _uploads.length;

  int get failedCount =>
      _uploads.where((u) => u.status == PhotoUploadStatus.failed).length;

  /// Foto confirmada por um envio (a seção a mostra e relê a lista).
  Stream<ServiceOrderPhoto> get confirmed => _confirmed.stream;

  /// Câmera ou galeria aberta.
  bool get isPicking => _picking;

  /// Abre a câmera ou a galeria e, com uma foto, começa o envio dela.
  Future<void> capture({
    required PhotoSource source,
    required PhotoCategory category,
    required int technicianId,
  }) async {
    if (_picking || isDisposed) return;
    _picking = true;
    final PickedPhoto? picked;
    try {
      picked = await _capture.picker.pick(source);
    } on PhotoAccessDeniedException {
      if (!isDisposed) emitError(PhotoAccessDeniedException.message);
      return;
    } on Object {
      if (!isDisposed) {
        emitError(
          source == PhotoSource.camera
              ? 'Não foi possível abrir a câmera.'
              : 'Não foi possível abrir a galeria.',
        );
      }
      return;
    } finally {
      _picking = false;
    }
    if (picked == null) return;
    if (isDisposed) {
      // A página saiu enquanto a câmera estava aberta: nada foi enviado.
      unawaited(picked.discard());
      return;
    }
    await _start(picked, category: category, technicianId: technicianId);
  }

  /// Foto de uma câmera aberta antes de o Android fechar o app: não se sabe
  /// de qual OS, categoria e técnico ela era, então ela não é enviada; o
  /// arquivo é apagado e o usuário é avisado para tirar de novo.
  ///
  /// Roda uma vez por controller (a seção chama ao aparecer).
  Future<void> recoverLostCapture() async {
    if (_lostChecked) return;
    _lostChecked = true;
    final PickedPhoto? lost;
    try {
      lost = await _capture.picker.retrieveLost();
    } on Object {
      return;
    }
    if (lost == null) return;
    unawaited(lost.discard());
    if (!isDisposed) emitError(lostCaptureMessage);
  }

  Future<void> _start(
    PickedPhoto picked, {
    required PhotoCategory category,
    required int technicianId,
  }) async {
    final upload = PhotoUpload._(
      localId: _newLocalId(),
      number: ++_sequence,
      category: category,
      technicianId: technicianId,
    );
    _uploads.add(upload);
    notifyListeners();

    try {
      upload._photo = await _capture.compressor.compress(picked.bytes);
    } on PhotoCompressionException catch (e) {
      _remove(upload);
      if (!isDisposed) emitError(e.message);
      return;
    } finally {
      // O original não fica guardado.
      unawaited(picked.discard());
    }
    if (isDisposed) {
      _remove(upload);
      return;
    }
    await _send(upload);
  }

  /// Tenta de novo um envio com falha, com o mesmo `localId`.
  Future<void> retry(String localId) async {
    final upload = _find(localId);
    if (upload == null ||
        upload._status != PhotoUploadStatus.failed ||
        !upload._canRetry) {
      return;
    }
    await _send(upload);
  }

  /// Desiste de um envio com falha: a foto pendente é cancelada no servidor
  /// e só então o envio some (e libera a vaga do limite). Se o `DELETE`
  /// falhar, o envio volta à falha, ainda contando no limite, e o descarte
  /// pode ser tentado de novo.
  Future<void> discard(String localId) async {
    final upload = _find(localId);
    if (upload == null || upload._status != PhotoUploadStatus.failed) return;
    final photoId = upload._photoId;
    if (photoId == null) {
      _repository.forgetIntent(upload.localId);
      _remove(upload);
      return;
    }
    upload._status = PhotoUploadStatus.discarding;
    notifyListeners();
    final result = await _repository.delete(
      orderId,
      photoId,
      technicianId: upload.technicianId,
    );
    switch (result) {
      case Ok():
        upload
          .._photoId = null
          .._intent = null;
        _repository.forgetIntent(upload.localId);
        _remove(upload);
      case Err(:final failure):
        upload._status = PhotoUploadStatus.failed;
        if (isDisposed) return;
        if (!failure.shownGlobally) {
          emitError(failure.photoMessageOr(discardFailedFallback));
        }
        notifyListeners();
    }
  }

  PhotoUpload? _find(String localId) {
    for (final u in _uploads) {
      if (u.localId == localId) return u;
    }
    return null;
  }

  void _remove(PhotoUpload upload) {
    if (_uploads.remove(upload)) notifyListeners();
  }

  /// Cancela a foto pendente do envio (`404` conta como sucesso). Falha aqui
  /// fica para a limpeza do servidor (pendentes vencidas).
  Future<void> _cancelPending(PhotoUpload upload) async {
    final photoId = upload._photoId;
    upload._photoId = null;
    upload._intent = null;
    _repository.forgetIntent(upload.localId);
    if (photoId == null) return;
    await _repository.delete(
      orderId,
      photoId,
      technicianId: upload.technicianId,
    );
  }

  void _setProgress(PhotoUpload upload, double value) {
    // Só redesenha a cada 1%.
    if ((value * 100).floor() == (upload._progress * 100).floor()) {
      upload._progress = value;
      return;
    }
    upload._progress = value;
    notifyListeners();
  }

  Future<void> _send(PhotoUpload upload) async {
    final photo = upload._photo!;
    upload
      .._status = PhotoUploadStatus.sending
      .._progress = 0
      .._errorMessage = null
      .._canRetry = false;
    notifyListeners();

    // 1. Intenção: reaproveitada enquanto as URLs valem.
    var intent = upload._intent;
    if (intent != null && !_clock().toUtc().isBefore(intent.expiresAt)) {
      intent = null;
    }
    if (intent == null) {
      // A pendente antiga ainda conta no limite: cancela antes da nova.
      if (upload._photoId != null) await _cancelPending(upload);
      final result = await _repository.createIntent(
        orderId,
        PhotoIntentRequest(
          category: upload.category,
          technicianId: upload.technicianId,
          contentType: photo.encoding.contentType,
          sizeBytes: photo.bytes.length,
          thumbnailSizeBytes: photo.thumbnail.length,
          width: photo.width,
          height: photo.height,
        ),
        localUploadId: upload.localId,
      );
      switch (result) {
        case Ok(:final value):
          intent = value;
          upload
            .._intent = value
            .._photoId = value.photoId
            .._mainSent = false
            .._thumbnailSent = false;
        case Err(:final failure):
          return _fail(upload, failure);
      }
    }
    _setProgress(upload, 0.05);

    // 2. PUT da foto e da miniatura, direto no storage.
    if (!upload._mainSent) {
      final result = await _repository.uploadToStorage(
        intent.uploadUrl,
        photo.bytes,
        requiredHeaders: intent.requiredHeaders,
        localUploadId: upload.localId,
        onProgress: (sent, total) =>
            _setProgress(upload, 0.05 + 0.8 * _ratio(sent, total)),
      );
      if (result case Err(:final failure)) return _fail(upload, failure);
      upload._mainSent = true;
    }
    if (!upload._thumbnailSent) {
      final result = await _repository.uploadToStorage(
        intent.thumbnailUploadUrl,
        photo.thumbnail,
        requiredHeaders: intent.requiredHeaders,
        localUploadId: upload.localId,
        onProgress: (sent, total) =>
            _setProgress(upload, 0.85 + 0.1 * _ratio(sent, total)),
      );
      if (result case Err(:final failure)) return _fail(upload, failure);
      upload._thumbnailSent = true;
    }
    _setProgress(upload, 0.95);

    // 3. Confirmação.
    final result = await _repository.confirm(orderId, intent.photoId);
    switch (result) {
      case Ok(:final value):
        _repository.forgetIntent(upload.localId);
        upload._photoId = null;
        if (!_confirmed.isClosed) _confirmed.add(value);
        _remove(upload);
      case Err(:final failure):
        _fail(upload, failure);
    }
  }

  static double _ratio(int sent, int total) =>
      total <= 0 ? 0 : (sent / total).clamp(0, 1).toDouble();

  void _fail(PhotoUpload upload, AppFailure failure) {
    switch (failure) {
      case RejectedFailure(code: PhotoErrorCode.uploadExpired):
        // URLs vencidas: a próxima tentativa cria outra intenção.
        upload._intent = null;
      case RejectedFailure(code: PhotoErrorCode.uploadInvalid):
        // O storage não tem os dois arquivos: envia os dois de novo.
        upload
          .._mainSent = false
          .._thumbnailSent = false;
      case NotFoundFailure():
        // A pendente sumiu (limpeza do servidor): começa do zero.
        upload
          .._intent = null
          .._photoId = null;
        _repository.forgetIntent(upload.localId);
      default:
        break;
    }
    if (isDisposed) {
      // Ninguém mais pode tentar de novo: não deixa pendente para trás.
      _uploads.remove(upload);
      unawaited(_cancelPending(upload));
      return;
    }

    final message = failure.photoMessageOr(sendFailedFallback);
    final retryable =
        failure.isRetryablePhotoFailure || failure is NotFoundFailure;
    if (!failure.shownGlobally) emitError(message);
    if (!retryable && upload._photoId == null) {
      // Limite, OS encerrada…: nada ficou no servidor, o aviso basta.
      _remove(upload);
      return;
    }
    upload
      .._status = PhotoUploadStatus.failed
      .._errorMessage = message
      .._canRetry = retryable;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final upload in _uploads) {
      if (upload._status == PhotoUploadStatus.failed) {
        unawaited(_cancelPending(upload));
      }
    }
    _uploads.removeWhere((u) => u._status == PhotoUploadStatus.failed);
    unawaited(_confirmed.close());
    super.dispose();
  }
}
