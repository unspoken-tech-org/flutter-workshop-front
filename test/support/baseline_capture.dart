import 'dart:convert';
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
/// além das famílias do Design System (`Inter`, `Plus Jakarta Sans`,
/// `JetBrains Mono` e `MaterialSymbolsOutlined`), evitando a fonte `Ahem`
/// (quadrados pretos) em capturas de `flutter test`.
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

  await loadDesignSystemFonts();
}

/// Carrega as famílias tipográficas do Design System "Bancada — Precisão
/// Técnica" (`assets/fonts/`) e a fonte embutida do pacote
/// `material_symbols_icons` (estilo Outlined).
Future<void> loadDesignSystemFonts() async {
  await _loadFontFamily('Inter', const [
    'assets/fonts/Inter/Inter-Regular.ttf',
    'assets/fonts/Inter/Inter-Medium.ttf',
    'assets/fonts/Inter/Inter-SemiBold.ttf',
  ]);
  await _loadFontFamily('Plus Jakarta Sans', const [
    'assets/fonts/PlusJakartaSans/PlusJakartaSans-SemiBold.ttf',
    'assets/fonts/PlusJakartaSans/PlusJakartaSans-Bold.ttf',
  ]);
  await _loadFontFamily('JetBrains Mono', const [
    'assets/fonts/JetBrainsMono/JetBrainsMono-Regular.ttf',
    'assets/fonts/JetBrainsMono/JetBrainsMono-Medium.ttf',
    'assets/fonts/JetBrainsMono/JetBrainsMono-SemiBold.ttf',
  ]);
  final materialSymbolsOutlined = _resolvePackageAsset(
    'material_symbols_icons',
    'lib/fonts/MaterialSymbolsOutlined.ttf',
  );
  // Ícones do pacote usam `fontPackage: 'material_symbols_icons'`, então o
  // motor procura a família com o prefixo `packages/<pacote>/`.
  await _loadFontFamily(
    'packages/material_symbols_icons/MaterialSymbolsOutlined',
    [materialSymbolsOutlined],
  );
  await _loadFontFamily('MaterialSymbolsOutlined', [materialSymbolsOutlined]);
}

Future<void> _loadFontFamily(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final fontFile = File(path);
    if (!fontFile.existsSync()) {
      throw StateError('Fonte não encontrada para $family: $path');
    }
    final bytes = fontFile.readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

/// Resolve o caminho de um asset dentro de um pacote usando o
/// `.dart_tool/package_config.json` (independente do cache do pub).
String _resolvePackageAsset(String package, String relativePath) {
  final configFile = File('.dart_tool/package_config.json');
  if (!configFile.existsSync()) {
    throw StateError(
      'package_config.json não encontrado para resolver $package.',
    );
  }
  final decoded =
      jsonDecode(configFile.readAsStringSync()) as Map<String, dynamic>;
  final packages = decoded['packages'] as List<dynamic>;
  for (final entry in packages) {
    final map = entry as Map<String, dynamic>;
    if (map['name'] != package) continue;
    final rootUri = Uri.parse(map['rootUri'] as String);
    final baseUri = Uri.parse(
      '${Uri.directory(configFile.absolute.parent.path)}/',
    );
    var resolvedRoot = rootUri.hasScheme
        ? rootUri
        : baseUri.resolveUri(rootUri);
    final rootString = resolvedRoot.toString();
    if (!rootString.endsWith('/')) {
      resolvedRoot = Uri.parse('$rootString/');
    }
    final fileUri = resolvedRoot.resolve(relativePath);
    if (fileUri.scheme == 'file') return File.fromUri(fileUri).path;
  }
  throw StateError('Pacote $package não encontrado no package_config.json.');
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
