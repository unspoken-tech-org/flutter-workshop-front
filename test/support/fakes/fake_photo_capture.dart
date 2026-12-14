import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_picker.dart';

/// Câmera/galeria falsa: devolve [next] (ou o que [onPick] decidir) e conta
/// os originais descartados.
class FakePhotoPicker extends Fake implements PhotoPicker {
  FakePhotoPicker({Uint8List? bytes})
    : bytes = bytes ?? Uint8List.fromList(List.filled(10, 1));

  final Uint8List bytes;
  final List<PhotoSource> sources = [];
  int discarded = 0;

  /// Troca o comportamento (ex.: `Completer` para segurar a câmera aberta).
  Future<PickedPhoto?> Function(PhotoSource source)? onPick;

  PickedPhoto photo() => PickedPhoto(
    bytes: bytes,
    discard: () async {
      discarded++;
    },
  );

  /// Foto devolvida por [retrieveLost] (Android fechou o app).
  bool hasLost = false;
  int lostChecks = 0;

  @override
  Future<PickedPhoto?> retrieveLost() async {
    lostChecks++;
    return hasLost ? photo() : null;
  }

  @override
  Future<PickedPhoto?> pick(PhotoSource source) {
    sources.add(source);
    final handler = onPick;
    if (handler != null) return handler(source);
    return Future.value(photo());
  }
}

/// Codificador falso: a "imagem" tem [sourceWidth]x[sourceHeight]; cada
/// chamada a [PhotoImageEncoder.encode] é registrada e devolve
/// [sizeFor] bytes. [probe] da saída devolve as medidas escaladas.
class FakePhotoImageEncoder extends Fake implements PhotoImageEncoder {
  FakePhotoImageEncoder({
    this.sourceWidth = 4000,
    this.sourceHeight = 3000,
    int Function(int shortSide, int quality, PhotoEncoding format)? sizeFor,
    this.webpSupported = true,
    this.gate,
  }) : sizeFor = sizeFor ?? ((shortSide, quality, format) => 1000 + shortSide);

  final int sourceWidth;
  final int sourceHeight;
  final int Function(int shortSide, int quality, PhotoEncoding format) sizeFor;
  final bool webpSupported;

  /// Segura a compressão até completar (ex.: página sai no meio).
  final Future<void>? gate;

  final List<
    ({int shortSide, int quality, PhotoEncoding format, bool keepExif})
  >
  encodes = [];
  final Map<int, ({int width, int height})> _sizes = {};

  @override
  Future<({int width, int height})> probe(Uint8List bytes) async {
    await gate;
    final known = _sizes[bytes.length];
    if (known != null) return known;
    return (width: sourceWidth, height: sourceHeight);
  }

  @override
  Future<Uint8List> encode(
    Uint8List source, {
    required int shortSide,
    required int quality,
    required PhotoEncoding format,
    required bool keepExif,
  }) async {
    encodes.add((
      shortSide: shortSide,
      quality: quality,
      format: format,
      keepExif: keepExif,
    ));
    if (format == PhotoEncoding.webp && !webpSupported) {
      throw UnsupportedError('webp');
    }
    final length = sizeFor(shortSide, quality, format);
    // Mesmo cálculo do plugin: lado menor = shortSide, sem ampliar.
    final short = sourceWidth < sourceHeight ? sourceWidth : sourceHeight;
    final scale = short / shortSide < 1 ? 1.0 : short / shortSide;
    _sizes[length] = (
      width: (sourceWidth / scale).floor(),
      height: (sourceHeight / scale).floor(),
    );
    return Uint8List(length);
  }
}
