import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Utilitários para capturar PNGs reais de telas/widgets via `flutter test`
/// (usados como baseline visual na Fase 1 do PRD e no check visual de onda).
///
/// Exemplo de execução (com script fora do Git, em `scratch/`):
/// ```bash
/// FLUTTER_ROOT=$(dirname "$(dirname "$(readlink -f "$(which flutter)")")")
/// flutter test --no-pub \
///   --dart-define=FLUTTER_ROOT="$FLUTTER_ROOT" \
///   --dart-define=BASELINE_OUT="/caminho/scratch" \
///   /caminho/scratch/capture_test.dart
/// ```

/// Carrega as fontes reais `Roboto` e `MaterialIcons` do cache do SDK Flutter,
/// evitando a fonte `Ahem` (quadrados pretos) em capturas de `flutter test`.
Future<void> loadRealFlutterFonts(String flutterRoot) async {
  if (flutterRoot.isEmpty) {
    throw ArgumentError(
      'FLUTTER_ROOT não informado para loadRealFlutterFonts.',
    );
  }
  final fontsDir = '$flutterRoot/bin/cache/artifacts/material_fonts';

  const robotoFiles = [
    'Roboto-Thin.ttf',
    'Roboto-Light.ttf',
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Black.ttf',
    'Roboto-Italic.ttf',
    'Roboto-BoldItalic.ttf',
  ];

  // Carrega a Roboto sob o nome oficial ('Roboto') e também sob os nomes
  // padrão do test runner ('FlutterTest' e 'Ahem'), evitando que qualquer
  // widget sem fontFamily explícito (ex.: Chip, Dropdown, Switch, Tooltip)
  // caia na fonte quadriculada Ahem.
  for (final family in const ['Roboto', 'FlutterTest', 'Ahem']) {
    final loader = FontLoader(family);
    for (final file in robotoFiles) {
      final fontFile = File('$fontsDir/$file');
      if (fontFile.existsSync()) {
        final bytes = fontFile.readAsBytesSync();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
    }
    await loader.load();
  }

  final icons = FontLoader('MaterialIcons');
  final iconFile = File('$fontsDir/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = iconFile.readAsBytesSync();
    icons.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await icons.load();
}

/// Aplica `fontFamily: 'Roboto'` no `textTheme` e nos `ButtonStyle` do tema
/// para que botões (`FilledButton`, `OutlinedButton`, `TextButton`,
/// `ElevatedButton`) também não caiam na fonte `Ahem` em ambiente de teste.
ThemeData withTestRoboto(ThemeData base) {
  ButtonStyle? patch(ButtonStyle? style) {
    if (style == null) return null;
    final original = style.textStyle;
    return style.copyWith(
      textStyle: WidgetStateProperty.resolveWith((states) {
        final resolved = original?.resolve(states) ?? const TextStyle();
        return resolved.copyWith(fontFamily: 'Roboto');
      }),
    );
  }

  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Roboto'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Roboto'),
    chipTheme: base.chipTheme.copyWith(
      labelStyle: base.chipTheme.labelStyle?.copyWith(fontFamily: 'Roboto'),
      secondaryLabelStyle: base.chipTheme.secondaryLabelStyle?.copyWith(
        fontFamily: 'Roboto',
      ),
    ),
    dialogTheme: base.dialogTheme.copyWith(
      titleTextStyle: base.dialogTheme.titleTextStyle?.copyWith(
        fontFamily: 'Roboto',
      ),
      contentTextStyle: base.dialogTheme.contentTextStyle?.copyWith(
        fontFamily: 'Roboto',
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: patch(base.filledButtonTheme.style),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: patch(base.outlinedButtonTheme.style),
    ),
    textButtonTheme: TextButtonThemeData(
      style: patch(base.textButtonTheme.style),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: patch(base.elevatedButtonTheme.style),
    ),
  );
}

/// Configura o viewport de captura (`Size(1280, 900)` Desktop ou
/// `Size(390, 844)` Mobile) e restaura automaticamente no `addTearDown`.
void configureBaselineViewport(
  WidgetTester tester, {
  required Size size,
  double devicePixelRatio = 1.0,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = devicePixelRatio;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

/// Captura o [RepaintBoundary] identificado por [boundaryKey] em PNG.
Future<void> captureBaselinePng(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String outputPath, {
  double pixelRatio = 1.5,
}) async {
  await tester.runAsync(() async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final pngBytes = byteData!.buffer.asUint8List();
    final outFile = File(outputPath);
    outFile.parent.createSync(recursive: true);
    await outFile.writeAsBytes(pngBytes);
  });
}
