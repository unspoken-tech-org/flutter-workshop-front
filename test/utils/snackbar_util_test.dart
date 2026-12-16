import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';

import '../support/widget_test_harness.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance() + 0.05;
  final lb = b.computeLuminance() + 0.05;
  return la > lb ? la / lb : lb / la;
}

Color _backgroundOf(WidgetTester tester, String message) {
  final container = tester.widget<Container>(
    find
        .ancestor(of: find.text(message), matching: find.byType(Container))
        .first,
  );
  return (container.decoration! as BoxDecoration).color!;
}

Future<void> _pumpApp(WidgetTester tester, Size size) async {
  configureDesktopTestViewport(tester, size: size);
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: SnackBarUtil().navigatorKey,
      home: const Scaffold(
        bottomNavigationBar: SizedBox(key: Key('rodape'), height: 69),
      ),
    ),
  );
}

void main() {
  testWidgets('cores do design system com contraste de 4,5:1', (tester) async {
    await _pumpApp(tester, const Size(390, 844));
    final util = SnackBarUtil();
    final variants = <(void Function(String), Color)>[
      (util.showSuccess, WsColors.success),
      (util.showError, WsColors.danger),
      (util.showInfo, WsColors.info),
      (util.showWarning, WsColors.warning),
    ];

    for (final (show, background) in variants) {
      show('mensagem');
      await tester.pump();

      expect(_backgroundOf(tester, 'mensagem'), background);
      final text = tester.widget<Text>(find.text('mensagem'));
      expect(
        _contrast(text.style!.color!, background),
        greaterThanOrEqualTo(4.5),
      );
    }
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('mensagem'), findsNothing);
  });

  testWidgets('no celular fica acima do rodapé fixo', (tester) async {
    await _pumpApp(tester, const Size(390, 844));
    SnackBarUtil().showSuccess('mensagem');
    await tester.pump();

    final message = tester.getRect(
      find
          .ancestor(of: find.text('mensagem'), matching: find.byType(Container))
          .first,
    );
    expect(
      message.bottom,
      lessThan(tester.getRect(find.byKey(const Key('rodape'))).top),
    );
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('no celular acompanha o teclado aberto', (tester) async {
    await _pumpApp(tester, const Size(390, 844));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    SnackBarUtil().showError('mensagem');
    await tester.pump();

    expect(tester.getRect(find.text('mensagem')).bottom, lessThan(844 - 300));
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('no desktop mantém a distância de 24px da base', (tester) async {
    await _pumpApp(tester, const Size(1280, 900));
    SnackBarUtil().showInfo('mensagem');
    await tester.pump();

    final message = tester.getRect(
      find
          .ancestor(of: find.text('mensagem'), matching: find.byType(Container))
          .first,
    );
    expect(message.bottom, 900 - 24);
    await tester.pump(const Duration(seconds: 4));
  });
}
