import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Câmera do leitor de QR, atrás de uma fronteira pequena para os widget
/// tests não dependerem de câmera.
///
/// Um objeto por abertura do leitor: quem cria chama [dispose].
abstract class QrCamera {
  /// Lanterna ligada.
  ValueListenable<bool> get torchOn;

  /// Prévia da câmera; [onCode] recebe o texto de cada código lido.
  Widget buildPreview({required ValueChanged<String> onCode});

  Future<void> start();

  Future<void> stop();

  Future<void> toggleTorch();

  Future<void> dispose();
}

/// Cria a câmera do leitor (injetada na rota).
typedef QrCameraFactory = QrCamera Function();

/// [QrCamera] com o `mobile_scanner`: só QR, câmera traseira.
///
/// A prévia ([MobileScanner]) liga a câmera ao entrar na árvore e a desliga
/// ao sair; o ciclo de vida do app (segundo plano) fica com a página.
class MobileScannerQrCamera implements QrCamera {
  MobileScannerQrCamera()
    : _controller = MobileScannerController(
        formats: const [BarcodeFormat.qrCode],
      ) {
    _controller.addListener(_syncTorch);
  }

  final MobileScannerController _controller;
  final ValueNotifier<bool> _torchOn = ValueNotifier(false);

  void _syncTorch() {
    _torchOn.value = _controller.value.torchState == TorchState.on;
  }

  @override
  ValueListenable<bool> get torchOn => _torchOn;

  @override
  Widget buildPreview({required ValueChanged<String> onCode}) {
    return MobileScanner(
      controller: _controller,
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          final raw = barcode.rawValue;
          if (raw != null) onCode(raw);
        }
      },
      errorBuilder: (context, error) => const _CameraErrorView(),
    );
  }

  /// Já ligada ou ligando (ex.: `autoStart` da prévia junto com a volta do
  /// app): no 7.5.0, `start()` durante `isStarting` lança
  /// `controllerInitializing`.
  @override
  Future<void> start() async {
    final state = _controller.value;
    if (state.isRunning || state.isStarting) return;
    try {
      await _controller.start();
    } on MobileScannerException {
      // Falha ao ligar já aparece na prévia (`errorBuilder`).
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _controller.stop();
    } on MobileScannerException {
      // Parar uma câmera que não ligou não tem o que desfazer.
    }
  }

  @override
  Future<void> toggleTorch() => _controller.toggleTorch();

  @override
  Future<void> dispose() async {
    _controller.removeListener(_syncTorch);
    _torchOn.dispose();
    await _controller.dispose();
  }
}

class _CameraErrorView extends StatelessWidget {
  const _CameraErrorView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Não foi possível abrir a câmera.',
          textAlign: TextAlign.center,
          style: WsTextStyles.body.copyWith(color: WsColors.onPrimary),
        ),
      ),
    );
  }
}
