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

/// A foto não ficou dentro dos limites do envio do seu perfil.
class PhotoCompressionException implements Exception {
  const PhotoCompressionException(this.message);

  /// Texto em pt-BR para o usuário.
  final String message;

  @override
  String toString() => 'PhotoCompressionException: $message';
}

/// Limites da imagem principal de um uso do [PhotoCompressor].
///
/// A regra (escada de qualidade em WebP, JPEG de reserva, sem EXIF) é a
/// mesma para todos os perfis; só mudam os limites.
class PhotoCompressionProfile {
  const PhotoCompressionProfile({
    required this.maxSide,
    required this.maxBytes,
    required this.tooLargeMessage,
    this.qualities = const [80, 70, 60],
  });

  /// Foto da OS (F2): até 2 MB, com miniatura.
  static const orderPhoto = PhotoCompressionProfile(
    maxSide: PhotoCompressor.maxSide,
    maxBytes: PhotoCompressor.maxBytes,
    tooLargeMessage: PhotoCompressor.tooLargeMessage,
    qualities: PhotoCompressor.qualities,
  );

  /// Foto da etiqueta (leitura do aparelho): até 900 KiB, sem miniatura.
  static const labelScan = PhotoCompressionProfile(
    maxSide: 1600,
    maxBytes: 921600,
    tooLargeMessage:
        'A foto ficou grande demais para enviar (mais de 900 KB). '
        'Tire outra foto.',
  );

  /// Lado maior da imagem, em px.
  final int maxSide;

  /// Teto da imagem codificada, em bytes.
  final int maxBytes;

  /// Qualidades tentadas em ordem até caber em [maxBytes].
  final List<int> qualities;

  /// Texto em pt-BR quando nenhuma qualidade cabe em [maxBytes].
  final String tooLargeMessage;
}

/// Imagem pronta para o envio, sem EXIF e sem miniatura.
class CompressedImage {
  const CompressedImage({
    required this.bytes,
    required this.encoding,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final PhotoEncoding encoding;
  final int width;
  final int height;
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

/// Regras de compressão de fotos, com os limites de [profile]:
///
/// - imagem em WebP q80 com o lado maior em até `profile.maxSide` px; acima
///   de `profile.maxBytes`, de novo em q70 e depois q60; ainda acima, desiste;
/// - [compress] (foto da OS) gera também a miniatura com o lado maior em até
///   [thumbnailMaxSide] px, até [maxThumbnailBytes]; [compressImage] não;
/// - WebP indisponível no aparelho: tudo em JPEG;
/// - sem EXIF (nem GPS), com a rotação do EXIF já aplicada aos pixels pelo
///   codificador; o original não é guardado.
class PhotoCompressor {
  const PhotoCompressor(
    this._encoder, {
    this.profile = PhotoCompressionProfile.orderPhoto,
  });

  final PhotoImageEncoder _encoder;
  final PhotoCompressionProfile profile;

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

  /// Foto e miniatura (foto da OS).
  Future<CompressedPhoto> compress(Uint8List original) {
    return _withFallback(original, (source, format) async {
      final image = await _encodeMain(original, source, format);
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
      return CompressedPhoto(
        bytes: image.bytes,
        thumbnail: thumbnail,
        encoding: format,
        width: image.width,
        height: image.height,
      );
    });
  }

  /// Só a imagem principal, sem miniatura (ex.: foto da etiqueta).
  Future<CompressedImage> compressImage(Uint8List original) {
    return _withFallback(
      original,
      (source, format) => _encodeMain(original, source, format),
    );
  }

  Future<T> _withFallback<T>(
    Uint8List original,
    Future<T> Function(({int width, int height}) source, PhotoEncoding format)
    run,
  ) async {
    final ({int width, int height}) source;
    try {
      source = await _encoder.probe(original);
    } on Object {
      throw const PhotoCompressionException(unreadableMessage);
    }
    try {
      return await run(source, PhotoEncoding.webp);
    } on PhotoCompressionException {
      rethrow;
    } on Object {
      // WebP indisponível: tudo em JPEG.
    }
    try {
      return await run(source, PhotoEncoding.jpeg);
    } on PhotoCompressionException {
      rethrow;
    } on Object {
      throw const PhotoCompressionException(unreadableMessage);
    }
  }

  Future<CompressedImage> _encodeMain(
    Uint8List original,
    ({int width, int height}) source,
    PhotoEncoding format,
  ) async {
    final shortSide = shortSideFor(
      source.width,
      source.height,
      profile.maxSide,
    );
    Uint8List? bytes;
    for (final quality in profile.qualities) {
      final encoded = await _encoder.encode(
        original,
        shortSide: shortSide,
        quality: quality,
        format: format,
        keepExif: false,
      );
      if (encoded.length <= profile.maxBytes) {
        bytes = encoded;
        break;
      }
    }
    if (bytes == null) throw PhotoCompressionException(profile.tooLargeMessage);

    final size = await _encoder.probe(bytes);
    if (math.max(size.width, size.height) > profile.maxSide) {
      throw const PhotoCompressionException(unreadableMessage);
    }
    return CompressedImage(
      bytes: bytes,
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
