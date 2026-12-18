import 'package:flutter/services.dart';

/// Orientações da tela, atrás de uma fronteira pequena para os testes
/// verificarem as chamadas.
///
/// O app fica em retrato; só a câmera da etiqueta libera paisagem.
abstract class CameraOrientation {
  /// Retrato e as duas paisagens (só com a câmera na tela).
  Future<void> allowLandscape();

  /// De volta ao retrato (`portraitUp`).
  Future<void> lockPortrait();
}

/// [CameraOrientation] com o `SystemChrome`.
class SystemCameraOrientation implements CameraOrientation {
  const SystemCameraOrientation();

  static const cameraOrientations = [
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  static const appOrientations = [DeviceOrientation.portraitUp];

  @override
  Future<void> allowLandscape() =>
      SystemChrome.setPreferredOrientations(cameraOrientations);

  @override
  Future<void> lockPortrait() =>
      SystemChrome.setPreferredOrientations(appOrientations);
}
