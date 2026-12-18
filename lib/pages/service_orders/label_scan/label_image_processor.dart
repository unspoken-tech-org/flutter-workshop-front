import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';
import 'package:image/image.dart' as img;

/// Foto da etiqueta pronta para o envio: recortada na moldura, com a rotação
/// do EXIF aplicada, sem metadados e dentro de 900 KiB. Só em memória.
class LabelCapture {
  const LabelCapture({required this.bytes, required this.mediaType});

  final Uint8List bytes;

  /// `image/webp` ou `image/jpeg`.
  final String mediaType;
}

/// Pedido de recorte: a foto original e onde a moldura estava na prévia.
class LabelCropRequest {
  const LabelCropRequest({
    required this.original,
    required this.previewSize,
    required this.viewfinder,
  });

  final Uint8List original;

  /// Tamanho da área da prévia na tela (a prévia cobre a área, `cover`).
  final Size previewSize;

  /// Retângulo da moldura, nas mesmas coordenadas de [previewSize].
  final Rect viewfinder;
}

/// Recorta a foto na moldura (ver [cropToViewfinder]).
typedef LabelImageCropper = Future<Uint8List> Function(LabelCropRequest);

/// Recorte em outro isolate, para não travar a prévia.
Future<Uint8List> _cropInIsolate(LabelCropRequest request) =>
    compute(cropToViewfinder, request);

/// Lado maior do recorte antes da compressão final (evita reencodar pixels
/// que o compressor vai descartar).
const int labelCropMaxSide = 1600;

/// Aplica a orientação do EXIF aos pixels, recorta o retângulo da moldura e
/// devolve um JPEG de alta qualidade **sem** metadados (EXIF/GPS).
///
/// A prévia cobre a área (`BoxFit.cover`) com a mesma proporção da foto, então
/// a moldura na tela corresponde ao retângulo calculado por
/// [viewfinderToImageRect]. Lança [PhotoCompressionException] quando a foto não
/// pode ser lida.
Uint8List cropToViewfinder(LabelCropRequest request) {
  final decoded = img.decodeImage(request.original);
  if (decoded == null) {
    throw const PhotoCompressionException(PhotoCompressor.unreadableMessage);
  }
  // EXIF aplicado aos pixels antes de descartar os metadados.
  final oriented = img.bakeOrientation(decoded);
  final rect = viewfinderToImageRect(
    imageSize: Size(oriented.width.toDouble(), oriented.height.toDouble()),
    previewSize: request.previewSize,
    viewfinder: request.viewfinder,
  );
  var cropped = img.copyCrop(
    oriented,
    x: rect.left.round(),
    y: rect.top.round(),
    width: math.max(1, rect.width.round()),
    height: math.max(1, rect.height.round()),
  );
  final longSide = math.max(cropped.width, cropped.height);
  if (longSide > labelCropMaxSide) {
    cropped = cropped.width >= cropped.height
        ? img.copyResize(cropped, width: labelCropMaxSide)
        : img.copyResize(cropped, height: labelCropMaxSide);
  }
  cropped.exif = img.ExifData();
  return img.encodeJpg(cropped, quality: 95);
}

/// Converte a moldura (coordenadas da prévia `cover`) para pixels da foto já
/// orientada, limitada à foto.
Rect viewfinderToImageRect({
  required Size imageSize,
  required Size previewSize,
  required Rect viewfinder,
}) {
  final full = Offset.zero & imageSize;
  if (previewSize.isEmpty || imageSize.isEmpty) return full;
  final scale = math.max(
    previewSize.width / imageSize.width,
    previewSize.height / imageSize.height,
  );
  final dx = (previewSize.width - imageSize.width * scale) / 2;
  final dy = (previewSize.height - imageSize.height * scale) / 2;
  final mapped = Rect.fromLTRB(
    (viewfinder.left - dx) / scale,
    (viewfinder.top - dy) / scale,
    (viewfinder.right - dx) / scale,
    (viewfinder.bottom - dy) / scale,
  ).intersect(full);
  if (mapped.width < 1 || mapped.height < 1) return full;
  return mapped;
}

/// Recorte na moldura + compressão do perfil
/// [PhotoCompressionProfile.labelScan] (900 KiB, sem miniatura).
class LabelImageProcessor {
  const LabelImageProcessor(
    this._compressor, {
    LabelImageCropper cropper = _cropInIsolate,
  }) : _cropper = cropper;

  /// Recorte em isolate e compressão com o codificador do aparelho.
  static const device = LabelImageProcessor(
    PhotoCompressor(
      FlutterImageCompressEncoder(),
      profile: PhotoCompressionProfile.labelScan,
    ),
  );

  final PhotoCompressor _compressor;
  final LabelImageCropper _cropper;

  /// Lança [PhotoCompressionException] com a mensagem para o usuário.
  Future<LabelCapture> process(LabelCropRequest request) async {
    final Uint8List cropped;
    try {
      cropped = await _cropper(request);
    } on PhotoCompressionException {
      rethrow;
    } on Object {
      throw const PhotoCompressionException(PhotoCompressor.unreadableMessage);
    }
    final image = await _compressor.compressImage(cropped);
    return LabelCapture(
      bytes: image.bytes,
      mediaType: image.encoding.contentType,
    );
  }
}
