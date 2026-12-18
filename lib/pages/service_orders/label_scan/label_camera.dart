import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A câmera não pode ser usada (sem câmera traseira, falha ao ligar ou
/// capturar).
class LabelCameraException implements Exception {
  const LabelCameraException(this.code);

  /// Código técnico (para telemetria; nunca texto do usuário).
  final String code;

  @override
  String toString() => 'LabelCameraException: $code';
}

/// Câmera da leitura de etiqueta, atrás de uma fronteira pequena para os
/// widget tests (e o E2E) não dependerem de câmera real.
///
/// Um objeto por abertura da tela: quem cria chama [dispose].
abstract class LabelCamera {
  /// Lanterna ligada.
  ValueListenable<bool> get torchOn;

  /// Prévia da câmera preenchendo o espaço disponível (recorte `cover`).
  Widget buildPreview(BuildContext context);

  /// Liga a câmera. Lança [LabelCameraException] quando ela não está
  /// disponível.
  Future<void> start();

  Future<void> stop();

  Future<void> toggleTorch();

  /// Foca no ponto [normalizedPoint] (0..1 nos dois eixos, sobre a prévia).
  Future<void> setFocusPoint(Offset normalizedPoint);

  /// Tira a foto e devolve os bytes originais (com EXIF), só em memória.
  Future<Uint8List> capture();

  Future<void> dispose();
}

/// Cria a câmera da leitura (injetada na tela).
typedef LabelCameraFactory = LabelCamera Function();

/// [LabelCamera] com o plugin `camera`: câmera traseira, sem áudio, JPEG.
class PluginLabelCamera implements LabelCamera {
  PluginLabelCamera({
    Future<List<CameraDescription>> Function() cameras = availableCameras,
  }) : _cameras = cameras;

  final Future<List<CameraDescription>> Function() _cameras;
  final ValueNotifier<bool> _torchOn = ValueNotifier(false);
  final ValueNotifier<CameraController?> _controller = ValueNotifier(null);
  bool _disposed = false;

  /// Abertura em curso: chamadas concorrentes esperam a mesma, sem criar
  /// um segundo [CameraController].
  Future<void>? _starting;

  @override
  ValueListenable<bool> get torchOn => _torchOn;

  @override
  Widget buildPreview(BuildContext context) {
    return ValueListenableBuilder<CameraController?>(
      valueListenable: _controller,
      builder: (context, controller, _) {
        if (controller == null || !controller.value.isInitialized) {
          return const SizedBox.expand();
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final landscape = constraints.maxWidth > constraints.maxHeight;
            final ratio = controller.value.aspectRatio;
            final previewRatio = landscape ? ratio : 1 / ratio;
            return ClipRect(
              child: SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: 1000 * previewRatio,
                    height: 1000,
                    child: CameraPreview(controller),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Future<void> start() {
    final pending = _starting;
    if (pending != null) return pending;
    final started = _start();
    _starting = started;
    return started.whenComplete(() {
      if (identical(_starting, started)) _starting = null;
    });
  }

  Future<void> _start() async {
    if (_disposed) return;
    final current = _controller.value;
    if (current != null) {
      if (current.value.isInitialized && current.value.isPreviewPaused) {
        await current.resumePreview();
      }
      return;
    }
    final List<CameraDescription> cameras;
    try {
      cameras = await _cameras();
    } on Object {
      throw const LabelCameraException('camera.list-failed');
    }
    final back = cameras
        .where((c) => c.lensDirection == CameraLensDirection.back)
        .firstOrNull;
    if (back == null) throw const LabelCameraException('camera.no-back');
    final controller = CameraController(
      back,
      ResolutionPreset.veryHigh,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await controller.initialize();
      await controller.setFocusMode(FocusMode.auto).catchError((Object _) {});
    } on Object {
      await controller.dispose();
      throw const LabelCameraException('camera.init-failed');
    }
    if (_disposed) {
      await controller.dispose();
      return;
    }
    _controller.value = controller;
  }

  @override
  Future<void> stop() async {
    final controller = _controller.value;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      if (_torchOn.value) {
        await controller.setFlashMode(FlashMode.off);
        _torchOn.value = false;
      }
      await controller.pausePreview();
    } on Object {
      // Parar uma câmera que já parou não tem o que desfazer.
    }
  }

  @override
  Future<void> toggleTorch() async {
    final controller = _controller.value;
    if (controller == null) return;
    final next = !_torchOn.value;
    await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
    _torchOn.value = next;
  }

  @override
  Future<void> setFocusPoint(Offset normalizedPoint) async {
    final controller = _controller.value;
    if (controller == null || !controller.value.focusPointSupported) return;
    await controller.setFocusPoint(normalizedPoint);
    if (controller.value.exposurePointSupported) {
      await controller.setExposurePoint(normalizedPoint);
    }
  }

  @override
  Future<Uint8List> capture() async {
    final controller = _controller.value;
    if (controller == null) {
      throw const LabelCameraException('camera.not-started');
    }
    final XFile file;
    try {
      file = await controller.takePicture();
    } on Object {
      throw const LabelCameraException('camera.capture-failed');
    }
    try {
      return await file.readAsBytes();
    } finally {
      // A foto fica só em memória: o arquivo temporário do plugin é apagado.
      if (!kIsWeb) {
        unawaited(
          File(file.path).delete().then((_) {}, onError: (Object _) {}),
        );
      }
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    final controller = _controller.value;
    // Os notifiers não são descartados: a prévia ainda pode estar ouvindo
    // enquanto a árvore desmonta.
    _controller.value = null;
    await controller?.dispose();
  }
}
