import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Configura o viewport de teste para desktop e restaura no teardown.
void configureDesktopTestViewport(
  WidgetTester tester, {
  Size size = const Size(1920, 1080),
  double devicePixelRatio = 1.0,
}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = devicePixelRatio;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

/// Simula a barra de navegação do Android, desenhada por cima do app (edge to
/// edge). Com DPR 1, [height] vale em pixels lógicos.
void simulateAndroidNavigationBar(WidgetTester tester, {double height = 48}) {
  tester.view.padding = FakeViewPadding(bottom: height);
  tester.view.viewPadding = FakeViewPadding(bottom: height);
  addTearDown(() {
    tester.view.resetPadding();
    tester.view.resetViewPadding();
  });
}

/// Monta [child] dentro de um [MaterialApp] com viewport desktop restaurável.
///
/// [textScaler] permite renderizar o widget com a escala de fonte do usuário
/// (ex.: `TextScaler.linear(1.25)`) sem alterar o viewport.
/// [scaffoldMessengerKey] com `SnackBarUtil().scaffoldKey` permite verificar as
/// mensagens exibidas.
Future<void> pumpAppWidget(
  WidgetTester tester,
  Widget child, {
  Size surfaceSize = const Size(1920, 1080),
  double devicePixelRatio = 1.0,
  TextScaler? textScaler,
  GlobalKey<ScaffoldMessengerState>? scaffoldMessengerKey,
}) async {
  configureDesktopTestViewport(
    tester,
    size: surfaceSize,
    devicePixelRatio: devicePixelRatio,
  );
  await tester.pumpWidget(
    MaterialApp(
      scaffoldMessengerKey: scaffoldMessengerKey,
      builder: textScaler == null
          ? null
          : (context, appChild) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: appChild!,
            ),
      home: child,
    ),
  );
}
