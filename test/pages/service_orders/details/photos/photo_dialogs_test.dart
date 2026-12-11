import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/photo_dialogs.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/os_qr_payload.dart';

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
}
