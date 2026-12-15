import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/photo_dialogs.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/os_qr_payload.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../support/fixtures/service_order_photo_list_fixture.dart';
import '../../../../support/widget_test_harness.dart';

void main() {
  test('payload do QR é exatamente workshop://os/{id}', () {
    expect(orderPhotoQrPayload(1234), 'workshop://os/1234');
  });

  test('ida e volta: o QR do desktop é lido pelo leitor do celular', () {
    for (final id in [1, 42, 1234, 999999999]) {
      expect(OsQrPayload.parse(orderPhotoQrPayload(id)), id);
    }
  });

  testWidgets('exclusão sem técnico válido exige escolher', (tester) async {
    String? result = 'não fechou';
    await pumpAppWidget(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await DeletePhotoDialog.show(
              context,
              photo: buildPhoto(),
              technicians: const ['Carlos', 'Rafael'],
              initialTechnicianName: 'Técnico removido',
            );
          },
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.textContaining('permanente'), findsOneWidget);
    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.deleteDialog.confirm'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Informe quem está excluindo'), findsOneWidget);
    expect(result, 'não fechou');

    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.deleteDialog.cancel'),
    );
    await tester.pumpAndSettle();
    expect(result, isNull);
  });

  testWidgets('exclusão com técnico válido devolve o nome escolhido', (
    tester,
  ) async {
    String? result = 'não fechou';
    await pumpAppWidget(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await DeletePhotoDialog.show(
              context,
              photo: buildPhoto(
                id: 104,
                category: PhotoCategory.defeito,
                technicianName: 'Rafael',
              ),
              technicians: const ['Carlos', 'Rafael'],
              initialTechnicianName: 'Rafael',
            );
          },
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Excluir foto?'), findsOneWidget);
    expect(find.textContaining('Defeito · Rafael'), findsWidgets);
    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.deleteDialog.confirm'),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DeletePhotoDialog), findsNothing);
    expect(result, 'Rafael');
  });

  testWidgets('QR mostra os passos, o payload e o uso reativo; Fechar fecha', (
    tester,
  ) async {
    final usage = ValueNotifier<int>(3);
    addTearDown(usage.dispose);

    await pumpAppWidget(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => PhotoQrDialog.show(
            context,
            orderId: 6,
            subtitle: 'OS-0006 · Notebook Lenovo · ThinkPad T14',
            listenable: usage,
            usage: () => '${usage.value}/8',
          ),
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Tirar fotos no celular'), findsWidgets);
    expect(
      find.text('OS-0006 · Notebook Lenovo · ThinkPad T14'),
      findsOneWidget,
    );
    expect(find.text('workshop://os/6'), findsOneWidget);
    expect(find.textContaining('(3/8 usadas)'), findsOneWidget);
    expect(find.text('Abra o app no celular'), findsOneWidget);
    expect(
      find.textContaining('Aponte a câmera para este código'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('orderDetails.photos.qrCode'),
      findsOneWidget,
    );
    final qr = tester.widget<QrImageView>(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(QrImageView),
      ),
    );
    expect(qr.semanticsLabel, 'workshop://os/6');

    usage.value = 8;
    await tester.pump();
    expect(find.textContaining('(8/8 usadas)'), findsOneWidget);

    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.qrDialog.done'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PhotoQrDialog), findsNothing);
  });

  testWidgets('QR fecha pelo X da janela', (tester) async {
    final usage = ValueNotifier<int>(0);
    addTearDown(usage.dispose);

    await pumpAppWidget(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => PhotoQrDialog.show(
            context,
            orderId: 6,
            subtitle: 'OS-0006',
            listenable: usage,
            usage: () => '0/8',
          ),
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.bySemanticsIdentifier('orderDetails.photos.qrDialog.close'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PhotoQrDialog), findsNothing);
  });
}
