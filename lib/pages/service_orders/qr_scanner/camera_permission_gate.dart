import 'package:permission_handler/permission_handler.dart';

/// Estado da permissão de câmera, do ponto de vista do leitor de QR.
enum CameraPermissionStatus {
  granted,

  /// Negada, mas o sistema ainda pode perguntar de novo.
  denied,

  /// Negada de vez (ou bloqueada): só nas configurações do sistema.
  permanentlyDenied,
}

/// Permissão de câmera atrás de uma fronteira pequena, para os widget tests.
abstract class CameraPermissionGate {
  /// Estado atual, sem perguntar ao usuário.
  Future<CameraPermissionStatus> check();

  /// Pede a permissão (o sistema pode não mostrar o diálogo).
  Future<CameraPermissionStatus> request();

  /// Abre as configurações do app no sistema.
  Future<bool> openSettings();
}

/// [CameraPermissionGate] com o `permission_handler`.
class PermissionHandlerCameraGate implements CameraPermissionGate {
  const PermissionHandlerCameraGate();

  @override
  Future<CameraPermissionStatus> check() async =>
      _map(await Permission.camera.status);

  @override
  Future<CameraPermissionStatus> request() async =>
      _map(await Permission.camera.request());

  @override
  Future<bool> openSettings() => openAppSettings();

  static CameraPermissionStatus _map(PermissionStatus status) {
    return switch (status) {
      PermissionStatus.granted ||
      PermissionStatus.limited => CameraPermissionStatus.granted,
      PermissionStatus.permanentlyDenied ||
      PermissionStatus.restricted => CameraPermissionStatus.permanentlyDenied,
      PermissionStatus.denied ||
      PermissionStatus.provisional => CameraPermissionStatus.denied,
    };
  }
}
