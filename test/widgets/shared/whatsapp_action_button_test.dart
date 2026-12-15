import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_action_button.dart';
import 'package:flutter_workshop_front/widgets/shared/whatsapp_icon.dart';

import '../../support/widget_test_harness.dart';

Widget _host({
  required String phone,
  String identifier = 'orderDetails.whatsapp.1',
  String? label,
  VoidCallback? onLaunched,
  WhatsAppUriLauncher? launcher,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: WhatsAppActionButton(
          phone: phone,
          phoneLabel: label,
          semanticsIdentifier: identifier,
          onLaunched: onLaunched,
          launcher: launcher ?? (_) async => true,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('expõe o identificador de semântica e o tooltip do telefone', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _host(
        phone: '11999998888',
        identifier: 'orderDetails.whatsapp.42',
        label: 'Esposa',
      ),
    );

    expect(
      find.bySemanticsIdentifier('orderDetails.whatsapp.42'),
      findsOneWidget,
    );
    expect(
      find.byTooltip('Abrir conversa no WhatsApp · Esposa'),
      findsOneWidget,
    );
  });

  testWidgets('abre o wa.me normalizado e dispara o registro assistido', (
    tester,
  ) async {
    final opened = <Uri>[];
    var launched = 0;

    await pumpAppWidget(
      tester,
      _host(
        phone: '(11) 99999-8888',
        launcher: (uri) async {
          opened.add(uri);
          return true;
        },
        onLaunched: () => launched++,
      ),
    );

    await tester.tap(find.bySemanticsIdentifier('orderDetails.whatsapp.1'));
    await tester.pumpAndSettle();

    expect(opened, hasLength(1));
    expect(opened.single.toString(), 'https://wa.me/5511999998888');
    expect(launched, 1);
  });

  testWidgets('mantém o registro assistido quando o link não abre', (
    tester,
  ) async {
    var launched = 0;

    await pumpAppWidget(
      tester,
      _host(
        phone: '1133334444',
        launcher: (_) async => false,
        onLaunched: () => launched++,
      ),
    );

    await tester.tap(find.bySemanticsIdentifier('orderDetails.whatsapp.1'));
    await tester.pumpAndSettle();

    expect(launched, 1);
  });

  testWidgets('não renderiza atalho para telefone inválido', (tester) async {
    await pumpAppWidget(tester, _host(phone: '123'));

    expect(find.byType(WhatsAppIcon), findsNothing);
    expect(find.bySemanticsIdentifier('orderDetails.whatsapp.1'), findsNothing);
  });

  testWidgets('no mobile o atalho tem área de toque de pelo menos 44x44', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _host(phone: '11999998888'),
      surfaceSize: const Size(400, 800),
    );

    final size = tester.getSize(
      find.descendant(
        of: find.bySemanticsIdentifier('orderDetails.whatsapp.1'),
        matching: find.byType(IconButton),
      ),
    );

    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
  });

  testWidgets('no desktop o atalho continua compacto', (tester) async {
    await pumpAppWidget(tester, _host(phone: '11999998888'));

    final size = tester.getSize(
      find.descendant(
        of: find.bySemanticsIdentifier('orderDetails.whatsapp.1'),
        matching: find.byType(IconButton),
      ),
    );

    expect(size.width, lessThan(44));
    expect(size.height, lessThan(44));

    final iconButton = tester.widget<IconButton>(
      find.descendant(
        of: find.bySemanticsIdentifier('orderDetails.whatsapp.1'),
        matching: find.byType(IconButton),
      ),
    );
    expect(iconButton.mouseCursor, SystemMouseCursors.click);
  });

  testWidgets('fallback com rótulo abre o wa.me com a mensagem preenchida', (
    tester,
  ) async {
    final opened = <Uri>[];
    await pumpAppWidget(
      tester,
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: WhatsAppActionButton(
              phone: '11999998888',
              semanticsIdentifier: 'orderDetails.contact.sendWhatsApp.5',
              label: 'Enviar pelo WhatsApp',
              message: 'Olá Maria, OS #10 pronta',
              launcher: (uri) async {
                opened.add(uri);
                return true;
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('Enviar pelo WhatsApp'), findsOneWidget);

    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.contact.sendWhatsApp.5'),
    );
    await tester.pumpAndSettle();

    expect(
      opened.single.toString(),
      'https://wa.me/5511999998888?text=Ol%C3%A1%20Maria%2C%20OS%20%2310%20pronta',
    );
  });
}
