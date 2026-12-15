import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';

import '../../support/widget_test_harness.dart';

Future<String?> _open(
  WidgetTester tester,
  WsDialog dialog, {
  bool settle = true,
}) async {
  configureDesktopTestViewport(tester);
  String? result = 'aberto';
  await tester.pumpWidget(
    MaterialApp(
      theme: WsTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              result = await showDialog<String>(
                context: context,
                builder: (_) => dialog,
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }
  return result;
}

void main() {
  testWidgets('renderiza header, corpo e rodapé padrão', (tester) async {
    await _open(
      tester,
      WsDialog(
        title: 'Unificar aparelhos',
        subtitle: '2 aparelhos selecionados',
        icon: Icons.merge,
        semanticsPrefix: 'test.dialog',
        body: const Text('Corpo'),
        secondaryAction: WsDialogAction(
          label: 'Cancelar',
          onPressed: () {},
          semanticsIdentifier: 'test.dialog.cancel',
        ),
        primaryAction: WsDialogAction(
          label: 'Unificar',
          onPressed: () {},
          semanticsIdentifier: 'test.dialog.submit',
        ),
      ),
    );

    expect(find.text('Unificar aparelhos'), findsOneWidget);
    expect(find.text('2 aparelhos selecionados'), findsOneWidget);
    expect(find.text('Corpo'), findsOneWidget);
    expect(find.byIcon(Icons.merge), findsOneWidget);
    expect(find.byType(OutlinedButton), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.byType(Divider), findsNothing);
    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.backgroundColor, WsColors.surface);
    final shape = dialog.shape! as RoundedRectangleBorder;
    expect(
      (shape.borderRadius as BorderRadius).topLeft,
      const Radius.circular(WsRadius.lg),
    );
    expect(shape.side.color, WsColors.border);
    expect(dialog.elevation, 3);
    expect(
      tester
          .getSize(
            find
                .descendant(
                  of: find.byType(Dialog),
                  matching: find.byType(ConstrainedBox),
                )
                .first,
          )
          .width,
      lessThanOrEqualTo(WsDialog.defaultMaxWidth),
    );
  });

  testWidgets('ações disparam callbacks pelo identificador', (tester) async {
    var cancel = 0;
    var submit = 0;
    await _open(
      tester,
      WsDialog(
        title: 'Título',
        semanticsPrefix: 'test.dialog',
        body: const SizedBox(),
        secondaryAction: WsDialogAction(
          label: 'Cancelar',
          onPressed: () => cancel++,
          semanticsIdentifier: 'test.dialog.cancel',
        ),
        primaryAction: WsDialogAction(
          label: 'Salvar',
          icon: Icons.check,
          onPressed: () => submit++,
          semanticsIdentifier: 'test.dialog.submit',
        ),
      ),
    );

    await tester.tap(find.bySemanticsIdentifier('test.dialog.cancel'));
    await tester.tap(find.bySemanticsIdentifier('test.dialog.submit'));
    expect(cancel, 1);
    expect(submit, 1);
  });

  testWidgets('fechar sem onClose fecha o diálogo', (tester) async {
    await _open(
      tester,
      const WsDialog(
        title: 'Título',
        semanticsPrefix: 'test.dialog',
        body: SizedBox(),
      ),
    );

    expect(find.byType(Divider), findsNothing);
    await tester.tap(find.bySemanticsIdentifier('test.dialog.close'));
    await tester.pumpAndSettle();
    expect(find.byType(WsDialog), findsNothing);
  });

  testWidgets('fechar chama onClose quando informado', (tester) async {
    var closed = 0;
    await _open(
      tester,
      WsDialog(
        title: 'Título',
        semanticsPrefix: 'test.dialog',
        body: const SizedBox(),
        onClose: () => closed++,
      ),
    );

    await tester.tap(find.bySemanticsIdentifier('test.dialog.close'));
    await tester.pumpAndSettle();
    expect(closed, 1);
    expect(find.byType(WsDialog), findsOneWidget);
  });

  testWidgets('ação destrutiva usa a cor de perigo', (tester) async {
    await _open(
      tester,
      WsDialog(
        title: 'Excluir',
        semanticsPrefix: 'test.dialog',
        body: const SizedBox(),
        primaryAction: WsDialogAction(
          label: 'Excluir',
          destructive: true,
          onPressed: () {},
          semanticsIdentifier: 'test.dialog.submit',
        ),
      ),
    );

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.style?.backgroundColor?.resolve({}), WsColors.danger);
  });

  testWidgets('corpo longo rola sem overflow', (tester) async {
    await _open(
      tester,
      WsDialog(
        title: 'Longo',
        semanticsPrefix: 'test.dialog',
        body: Column(children: [for (var i = 0; i < 80; i++) Text('Linha $i')]),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });

  testWidgets('tom success colore badge e ação primária', (tester) async {
    await _open(
      tester,
      WsDialog(
        title: 'OS aberta',
        icon: Icons.check_circle_outline,
        tone: WsDialogTone.success,
        semanticsPrefix: 'test.dialog',
        body: const Text('Corpo'),
        primaryAction: WsDialogAction(
          label: 'Concluir',
          onPressed: () {},
          semanticsIdentifier: 'test.dialog.submit',
        ),
      ),
    );

    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatar.backgroundColor, WsColors.successTint);
    expect(avatar.foregroundColor, WsColors.successText);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.style?.backgroundColor?.resolve({}), WsColors.secondaryDark);
  });

  testWidgets('isLoading desabilita ações e mostra progresso', (tester) async {
    var submitted = 0;
    await _open(
      tester,
      settle: false,
      WsDialog(
        title: 'Salvando',
        semanticsPrefix: 'test.dialog',
        body: const Text('Corpo'),
        secondaryAction: WsDialogAction(
          label: 'Cancelar',
          onPressed: () {},
          semanticsIdentifier: 'test.dialog.cancel',
        ),
        primaryAction: WsDialogAction(
          label: 'Salvar',
          isLoading: true,
          onPressed: () => submitted++,
          semanticsIdentifier: 'test.dialog.submit',
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    final primary = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(primary.onPressed, isNull);
    final secondary = tester.widget<OutlinedButton>(
      find.byType(OutlinedButton),
    );
    expect(secondary.onPressed, isNull);
    await tester.tap(find.bySemanticsIdentifier('test.dialog.submit'));
    expect(submitted, 0);
  });

  testWidgets('summary list renderiza rótulos e valores', (tester) async {
    await _open(
      tester,
      const WsDialog(
        title: 'Resumo',
        semanticsPrefix: 'test.dialog',
        body: WsDialogSummaryList(
          items: [
            WsDialogSummaryItem(label: 'Cliente', value: 'Maria'),
            WsDialogSummaryItem(label: 'Garantia', value: '90 dias'),
          ],
        ),
      ),
    );

    expect(find.byType(WsDialogCallout), findsOneWidget);
    expect(find.text('Cliente'), findsOneWidget);
    expect(find.text('Maria'), findsOneWidget);
    expect(find.text('Garantia'), findsOneWidget);
    expect(find.text('90 dias'), findsOneWidget);
  });

  testWidgets('size lg respeita a largura canônica', (tester) async {
    await _open(
      tester,
      const WsDialog(
        title: 'Largo',
        size: WsDialogSize.lg,
        semanticsPrefix: 'test.dialog',
        body: SizedBox(),
      ),
    );

    expect(
      tester
          .getSize(
            find
                .descendant(
                  of: find.byType(Dialog),
                  matching: find.byType(ConstrainedBox),
                )
                .first,
          )
          .width,
      lessThanOrEqualTo(WsDialogSize.lg.maxWidth),
    );
  });
}
