import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/camera_orientation.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_telemetry.dart';

/// Câmera falsa: prévia vazia; [captureGate] segura a captura.
class FakeLabelCamera implements LabelCamera {
  FakeLabelCamera({this.startError, this.captureError});

  final ValueNotifier<bool> _torchOn = ValueNotifier(false);

  /// Erro lançado por [start] (câmera indisponível).
  Object? startError;

  /// Erro lançado por [capture].
  Object? captureError;

  /// Segura [capture] até completar (captura em curso).
  Completer<void>? captureGate;

  Uint8List photo = Uint8List.fromList([1, 2, 3]);

  int startCalls = 0;
  int stopCalls = 0;
  int captureCalls = 0;
  final focusPoints = <Offset>[];
  bool disposed = false;

  @override
  ValueListenable<bool> get torchOn => _torchOn;

  @override
  Widget buildPreview(BuildContext context) => const ColoredBox(
    key: ValueKey('fakeLabelCamera.preview'),
    color: Color(0xFF111827),
  );

  @override
  Future<void> start() async {
    startCalls++;
    final error = startError;
    if (error != null) throw error;
  }

  @override
  Future<void> stop() async => stopCalls++;

  @override
  Future<void> toggleTorch() async => _torchOn.value = !_torchOn.value;

  @override
  Future<void> setFocusPoint(Offset normalizedPoint) async =>
      focusPoints.add(normalizedPoint);

  @override
  Future<Uint8List> capture() async {
    captureCalls++;
    await captureGate?.future;
    final error = captureError;
    if (error != null) throw error;
    return photo;
  }

  @override
  Future<void> dispose() async => disposed = true;
}

/// Orientação falsa: guarda cada chamada em [calls].
class FakeCameraOrientation implements CameraOrientation {
  final calls = <String>[];

  @override
  Future<void> allowLandscape() async => calls.add('allowLandscape');

  @override
  Future<void> lockPortrait() async => calls.add('lockPortrait');
}

/// Telemetria que guarda os registros já filtrados.
class RecordingLabelScanTelemetry extends LabelScanTelemetry {
  final records = <LabelScanTelemetryRecord>[];

  List<LabelScanEvent> get events => [for (final r in records) r.event];

  @override
  void emit(LabelScanTelemetryRecord record) => records.add(record);
}
