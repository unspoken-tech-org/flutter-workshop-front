import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Formato dos dois arquivos da foto (foto e miniatura usam o mesmo).
enum PhotoEncoding {
  webp('image/webp'),
  jpeg('image/jpeg');

  const PhotoEncoding(this.contentType);

  final String contentType;
}

/// Codificador de imagem atrás de uma fronteira pequena, para os testes não
/// dependerem do plugin.
abstract class PhotoImageEncoder {
  /// Largura e altura da imagem codificada em [bytes].
  Future<({int width, int height})> probe(Uint8List bytes);

  /// Reduz [source] até o lado menor ter [shortSide] px (nunca amplia) e
  /// codifica em [format] com [quality]. Lança [UnsupportedError] (ou outra
  /// exceção) quando o formato não está disponível no aparelho.
  Future<Uint8List> encode(
    Uint8List source, {
    required int shortSide,
    required int quality,
    required PhotoEncoding format,
    required bool keepExif,
  });
}

/// [PhotoImageEncoder] com o `flutter_image_compress` (rotação do EXIF
/// aplicada aos pixels) e o decodificador do Flutter para as medidas.
class FlutterImageCompressEncoder implements PhotoImageEncoder {
  const FlutterImageCompressEncoder();

  @override
  Future<({int width, int height})> probe(Uint8List bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final size = (width: descriptor.width, height: descriptor.height);
      descriptor.dispose();
      return size;
    } finally {
      buffer.dispose();
    }
  }

  @override
  Future<Uint8List> encode(
    Uint8List source, {
    required int shortSide,
    required int quality,
    required PhotoEncoding format,
    required bool keepExif,
  }) {
    // O plugin escala por min(w/minWidth, h/minHeight): com os dois iguais
    // ao lado menor desejado, a orientação (EXIF) não muda o resultado.
    return FlutterImageCompress.compressWithList(
      source,
      minWidth: shortSide,
      minHeight: shortSide,
      quality: quality,
      format: switch (format) {
        PhotoEncoding.webp => CompressFormat.webp,
        PhotoEncoding.jpeg => CompressFormat.jpeg,
      },
      keepExif: keepExif,
    );
  }
}

/// A foto não ficou dentro dos limites do envio (2 MB).
class PhotoCompressionException implements Exception {
  const PhotoCompressionException(this.message);

  /// Texto em pt-BR para o usuário.
  final String message;

  @override
  String toString() => 'PhotoCompressionException: $message';
}

/// Foto pronta para o envio: foto e miniatura no mesmo [encoding], sem EXIF.
class CompressedPhoto {
  const CompressedPhoto({
    required this.bytes,
    required this.thumbnail,
    required this.encoding,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final Uint8List thumbnail;
  final PhotoEncoding encoding;

  /// Medidas reais da foto (não da miniatura).
  final int width;
  final int height;
}

/// Regras de compressão da foto da OS:
///
/// - foto em WebP q80 com o lado maior em até [maxSide] px; acima de
///   [maxBytes], de novo em q70 e depois q60; ainda acima, desiste;
/// - miniatura com o lado maior em até [thumbnailMaxSide] px, até
///   [maxThumbnailBytes];
/// - WebP indisponível no aparelho: as duas em JPEG;
/// - sem EXIF (nem GPS); o original não é guardado.
class PhotoCompressor {
  const PhotoCompressor(this._encoder);

  final PhotoImageEncoder _encoder;

  static const int maxSide = 1600;
  static const int thumbnailMaxSide = 320;
  static const int maxBytes = 2097152;
  static const int maxThumbnailBytes = 204800;
  static const List<int> qualities = [80, 70, 60];
  static const int thumbnailQuality = 70;

  static const tooLargeMessage =
      'A foto ficou grande demais para enviar (mais de 2 MB). '
      'Tente outra foto.';
  static const thumbnailTooLargeMessage =
      'A miniatura da foto ficou grande demais para enviar (mais de 200 KB). '
      'Tente outra foto.';
  static const unreadableMessage =
      'Não foi possível ler a foto. Tente de novo ou escolha outra.';

  Future<CompressedPhoto> compress(Uint8List original) async {
    final ({int width, int height}) source;
    try {
      source = await _encoder.probe(original);
    } on Object {
      throw const PhotoCompressionException(unreadableMessage);
    }
    try {
      return await _compressAs(original, source, PhotoEncoding.webp);
    } on PhotoCompressionException {
      rethrow;
    } on Object {
      // WebP indisponível: as duas em JPEG.
    }
    try {
      return await _compressAs(original, source, PhotoEncoding.jpeg);
    } on PhotoCompressionException {
      rethrow;
    } on Object {
      throw const PhotoCompressionException(unreadableMessage);
    }
  }

  Future<CompressedPhoto> _compressAs(
    Uint8List original,
    ({int width, int height}) source,
    PhotoEncoding format,
  ) async {
    final shortSide = shortSideFor(source.width, source.height, maxSide);
    Uint8List? bytes;
    for (final quality in qualities) {
      final encoded = await _encoder.encode(
        original,
        shortSide: shortSide,
        quality: quality,
        format: format,
        keepExif: false,
      );
      if (encoded.length <= maxBytes) {
        bytes = encoded;
        break;
      }
    }
    if (bytes == null) throw const PhotoCompressionException(tooLargeMessage);

    final thumbnail = await _encoder.encode(
      original,
      shortSide: shortSideFor(source.width, source.height, thumbnailMaxSide),
      quality: thumbnailQuality,
      format: format,
      keepExif: false,
    );
    if (thumbnail.length > maxThumbnailBytes) {
      throw const PhotoCompressionException(thumbnailTooLargeMessage);
    }

    final size = await _encoder.probe(bytes);
    if (math.max(size.width, size.height) > maxSide) {
      throw const PhotoCompressionException(unreadableMessage);
    }
    return CompressedPhoto(
      bytes: bytes,
      thumbnail: thumbnail,
      encoding: format,
      width: size.width,
      height: size.height,
    );
  }

  /// Lado menor que deixa o lado maior em até [longSide] px (sem ampliar).
  static int shortSideFor(int width, int height, int longSide) {
    final long = math.max(width, height);
    final short = math.min(width, height);
    if (long <= longSide) return short;
    return math.max(1, (short * longSide / long).floor());
  }
}
