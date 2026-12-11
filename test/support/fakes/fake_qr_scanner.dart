import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/camera_permission_gate.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/qr_camera.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Câmera falsa: a prévia é um quadro vazio e [emit] simula uma leitura.
class FakeQrCamera implements QrCamera {
  final ValueNotifier<bool> _torchOn = ValueNotifier(false);
  ValueChanged<String>? _onCode;

  int startCalls = 0;
  int stopCalls = 0;
  bool disposed = false;

  /// Simula a câmera ainda ligando: `start`/`stop` lançam como o
  /// `mobile_scanner` 7.5.0 (`controllerInitializing`).
  bool starting = false;

  static const _initializing = MobileScannerException(
    errorCode: MobileScannerErrorCode.controllerInitializing,
  );

  /// Simula o scanner entregando [raw].
  void emit(String raw) => _onCode?.call(raw);

  @override
  ValueListenable<bool> get torchOn => _torchOn;

  @override
  Widget buildPreview({required ValueChanged<String> onCode}) {
    _onCode = onCode;
    return const ColoredBox(
      key: ValueKey('fakeQrCamera.preview'),
      color: Color(0xFF111827),
    );
  }

  @override
  Future<void> start() async {
    startCalls++;
    if (starting) throw _initializing;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    if (starting) throw _initializing;
  }

  @override
  Future<void> toggleTorch() async => _torchOn.value = !_torchOn.value;

  @override
  Future<void> dispose() async {
    disposed = true;
    _torchOn.dispose();
  }
}

/// Permissão de câmera falsa, com respostas programáveis.
class FakeCameraPermissionGate implements CameraPermissionGate {
  FakeCameraPermissionGate({
    this.status = CameraPermissionStatus.granted,
    CameraPermissionStatus? requestResult,
  }) : requestResult = requestResult ?? status;

  /// Resposta de [check].
  CameraPermissionStatus status;

  /// Resposta de [request].
  CameraPermissionStatus requestResult;

  int requestCalls = 0;
  int openSettingsCalls = 0;

  @override
  Future<CameraPermissionStatus> check() async => status;

  @override
  Future<CameraPermissionStatus> request() async {
    requestCalls++;
    status = requestResult;
    return requestResult;
  }

  @override
  Future<bool> openSettings() async {
    openSettingsCalls++;
    return true;
  }
}
