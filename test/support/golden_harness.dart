import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';

import 'baseline_capture.dart';

/// Carrega as fontes reais do Design System para goldens determinísticos.
Future<void> loadGoldenFonts() => loadDesignSystemFonts();

/// Monta o widget num viewport fixo com `textScaleFactor` 1 e o tema do app.
Future<void> pumpGoldenWidget(
  WidgetTester tester, {
  required Widget child,
  Size size = const Size(1280, 960),
  double devicePixelRatio = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = devicePixelRatio;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: WsTheme.light(disablePageTransitions: true),
      builder: (context, appChild) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: appChild!,
      ),
      home: child,
    ),
  );
  await tester.pump();
}

/// Comparador de goldens com tolerância de pixels (0,5% por padrão), para
/// absorver diferenças mínimas de rasterização entre máquinas Linux.
class WsPixelsToleranceComparator extends LocalFileComparator {
  WsPixelsToleranceComparator(super.testFile, {this.maxDiffPercent = 0.005})
    : assert(
        maxDiffPercent >= 0 && maxDiffPercent <= 1,
        'maxDiffPercent deve estar entre 0 e 1.',
      );

  final double maxDiffPercent;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    final passed = result.passed || result.diffPercent <= maxDiffPercent;
    if (passed) {
      result.dispose();
      return true;
    }

    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}

/// Instala o comparador com tolerância com base em `test/goldens/`.
///
/// Funciona também quando o teste roda empacotado em `.dart_tool/ci_tests`
/// (`scripts/ci/run_checks.sh`), pois a base é ancorada na raiz do repositório.
WsPixelsToleranceComparator installGoldenComparator({
  double maxDiffPercent = 0.005,
}) {
  final testFile = Uri.file(
    '${Directory.current.path}/test/goldens/_golden_base_test.dart',
  );
  return WsPixelsToleranceComparator(testFile, maxDiffPercent: maxDiffPercent);
}
