import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';
import 'package:image_picker/image_picker.dart';

/// De onde vem a foto.
enum PhotoSource { camera, gallery }

/// Foto escolhida, ainda sem compressão.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.discard});

  final Uint8List bytes;

  /// Apaga o arquivo original (cópia temporária do app).
  final Future<void> Function() discard;
}

/// O sistema negou o acesso à câmera.
class PhotoAccessDeniedException implements Exception {
  const PhotoAccessDeniedException();

  static const message =
      'Sem acesso à câmera. Libere a permissão nas configurações do Android.';
}

/// Câmera e galeria atrás de uma fronteira pequena, para os widget tests.
abstract class PhotoPicker {
  /// `null` quando o usuário cancelou. Lança [PhotoAccessDeniedException]
  /// sem permissão de câmera.
  Future<PickedPhoto?> pick(PhotoSource source);

  /// Foto tirada antes de o Android fechar o app (com a câmera aberta);
  /// `null` quando não há.
  Future<PickedPhoto?> retrieveLost();
}

/// [PhotoPicker] com o `image_picker`, sem metadados e sem redimensionar
/// (a compressão é feita depois, pelo [PhotoCompressor]).
///
/// No Android, a permissão de câmera (declarada no manifesto para o leitor
/// de QR) é pedida pelo próprio plugin ao abrir a câmera.
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker() : _picker = ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async {
    final XFile? file;
    try {
      file = await _picker.pickImage(
        source: switch (source) {
          PhotoSource.camera => ImageSource.camera,
          PhotoSource.gallery => ImageSource.gallery,
        },
        requestFullMetadata: false,
      );
    } on PlatformException catch (e) {
      if (e.code == 'camera_access_denied') {
        throw const PhotoAccessDeniedException();
      }
      rethrow;
    }
    if (file == null) return null;
    final path = file.path;
    return PickedPhoto(
      bytes: await file.readAsBytes(),
      discard: () => _deleteTemp(path),
    );
  }

  @override
  Future<PickedPhoto?> retrieveLost() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    final response = await _picker.retrieveLostData();
    final file = response.file;
    if (response.isEmpty || file == null) return null;
    final path = file.path;
    return PickedPhoto(
      bytes: await file.readAsBytes(),
      discard: () => _deleteTemp(path),
    );
  }

  static Future<void> _deleteTemp(String path) async {
    if (kIsWeb) return;
    try {
      await File(path).delete();
    } on FileSystemException {
      // Já apagado (ou fora do alcance do app): nada a fazer.
    }
  }
}

/// Captura de fotos da OS: câmera/galeria e compressão.
class PhotoCapture {
  const PhotoCapture({required this.picker, required this.compressor});

  final PhotoPicker picker;
  final PhotoCompressor compressor;
}

/// [PhotoCapture] do aparelho; `null` onde não há captura (web, desktop e
/// iOS, que ainda não declara `NSCameraUsageDescription` no `Info.plist`).
PhotoCapture? platformPhotoCapture() {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
  return PhotoCapture(
    picker: ImagePickerPhotoPicker(),
    compressor: const PhotoCompressor(FlutterImageCompressEncoder()),
  );
}
