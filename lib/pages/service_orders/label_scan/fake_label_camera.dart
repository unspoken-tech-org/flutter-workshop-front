import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_image_processor.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/camera_permission_gate.dart';
import 'package:image/image.dart' as img;

/// Prefixo do marcador lido pelo `FakeLabelExtractor` do backend.
const labelFixtureMarkerPrefix = 'WORKSHOP_LABEL_FIXTURE:';

/// Insere um segmento COM (`FF FE`) com [comment] logo após o SOI de um JPEG.
/// Mantém os magic bytes `FF D8 FF` e a imagem decodificável.
Uint8List injectJpegComment(Uint8List jpeg, String comment) {
  if (jpeg.length < 3 || jpeg[0] != 0xFF || jpeg[1] != 0xD8) {
    throw ArgumentError('not a JPEG');
  }
  final payload = ascii.encode(comment);
  final length = payload.length + 2;
  final segment = <int>[0xFF, 0xFE, length >> 8, length & 0xFF, ...payload];
  return Uint8List.fromList([
    ...jpeg.sublist(0, 2),
    ...segment,
    ...jpeg.sublist(2),
  ]);
}

/// JPEG sintético válido (decodificável por `package:image`) com o marcador
/// `WORKSHOP_LABEL_FIXTURE:<fixture>` num segmento COM.
Uint8List buildLabelFixtureJpeg(String fixture) {
  final image = img.Image(width: 64, height: 40);
  img.fill(image, color: img.ColorRgb8(240, 240, 240));
  img.fillRect(
    image,
    x1: 8,
    y1: 12,
    x2: 56,
    y2: 28,
    color: img.ColorRgb8(20, 20, 20),
  );
  final jpeg = img.encodeJpg(image, quality: 90);
  return injectJpegComment(jpeg, '$labelFixtureMarkerPrefix$fixture');
}

/// Hook de E2E (WORKS-167), ligado só por `AppConfig.fakeLabelCamera`
/// (`!kReleaseMode` + `--dart-define=WORKSHOP_FAKE_LABEL_CAMERA=true`).
///
/// Câmera fake: sem plugin (o Linux não tem `camera`); captura a fixture.
class FakeLabelCamera implements LabelCamera {
  FakeLabelCamera({this.fixture = 'FULL'});

  /// Chave da fixture (`FULL`, `EMPTY`, `BLURRY`...).
  final String fixture;

  final ValueNotifier<bool> _torch = ValueNotifier(false);

  @override
  ValueListenable<bool> get torchOn => _torch;

  @override
  Widget buildPreview(BuildContext context) =>
      const ColoredBox(color: WsColors.textSecondary, child: SizedBox.expand());

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> toggleTorch() async => _torch.value = !_torch.value;

  @override
  Future<void> setFocusPoint(Offset normalizedPoint) async {}

  @override
  Future<Uint8List> capture() async => buildLabelFixtureJpeg(fixture);

  @override
  Future<void> dispose() async {}
}

/// Processador do modo fake: o recorte/compressão real re-codifica a imagem
/// e remove o COM, então aqui a fixture (já pequena e JPEG válido) passa
/// intacta. O [LabelImageProcessor] real não é alterado.
class FakeLabelImageProcessor implements LabelImageProcessor {
  const FakeLabelImageProcessor();

  @override
  Future<LabelCapture> process(LabelCropRequest request) async {
    // Valida que a fixture decodifica, como o pipeline real exigiria.
    if (img.decodeJpg(request.original) == null) {
      throw ArgumentError('fixture JPEG inválido');
    }
    return LabelCapture(bytes: request.original, mediaType: 'image/jpeg');
  }
}

/// Permissão sempre concedida (Linux/E2E sem `permission_handler`).
class GrantedCameraPermissionGate implements CameraPermissionGate {
  const GrantedCameraPermissionGate();

  @override
  Future<CameraPermissionStatus> check() async =>
      CameraPermissionStatus.granted;

  @override
  Future<CameraPermissionStatus> request() async =>
      CameraPermissionStatus.granted;

  @override
  Future<bool> openSettings() async => false;
}
