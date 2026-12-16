import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';

import '../../support/fixtures/service_order_photo_list_fixture.dart';
import '../../support/widget_test_harness.dart';

ImageProvider _noImage(String _) => const AssetImage('missing.png');

void main() {
  test('orderPhotosForDisplay: categoria, depois data, depois id', () {
    final photos = [
      buildPhoto(id: 3, category: PhotoCategory.pronto),
      buildPhoto(
        id: 2,
        category: PhotoCategory.entrada,
        createdAt: DateTime.utc(2026, 1, 2),
      ),
      buildPhoto(
        id: 1,
        category: PhotoCategory.entrada,
        createdAt: DateTime.utc(2026, 1, 1),
      ),
      buildPhoto(id: 4, category: PhotoCategory.defeito),
    ];
    expect(orderPhotosForDisplay(photos).map((p) => p.id), [1, 2, 4, 3]);
  });

  testWidgets('omite categorias vazias e abre a foto pelo id', (tester) async {
    ServiceOrderPhoto? opened;
    await pumpAppWidget(
      tester,
      Scaffold(
        body: SizedBox(
          width: 360,
          child: WsPhotoGrid(
            photos: [
              buildPhoto(id: 7, category: PhotoCategory.pronto),
              buildPhoto(id: 8, category: PhotoCategory.entrada),
            ],
            semanticsPrefix: 'test.photos',
            imageProvider: _noImage,
            onTap: (p) => opened = p,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('ENTRADA'), findsOneWidget);
    expect(find.text('DEFEITO'), findsNothing);
    expect(find.text('PRONTO'), findsOneWidget);
    expect(find.byKey(const ValueKey(7)), findsOneWidget);

    await tester.tap(find.bySemanticsIdentifier('test.photos.photo.7'));
    expect(opened?.id, 7);
  });

  testWidgets('modo de seleção marca/desmarca em vez de abrir', (tester) async {
    final changes = <(int, bool)>[];
    var opened = false;
    await pumpAppWidget(
      tester,
      Scaffold(
        body: SizedBox(
          width: 360,
          child: WsPhotoGrid(
            photos: [buildPhoto(id: 1), buildPhoto(id: 2)],
            semanticsPrefix: 'test.photos',
            imageProvider: _noImage,
            columns: 3,
            selectionMode: true,
            selectedIds: const {2},
            onTap: (_) => opened = true,
            onSelectionChanged: (p, selected) => changes.add((p.id, selected)),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.bySemanticsIdentifier('test.photos.photo.1'));
    await tester.tap(find.bySemanticsIdentifier('test.photos.photo.2'));

    expect(changes, [(1, true), (2, false)]);
    expect(opened, isFalse);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('reloadToken recarrega miniatura que falhou com a mesma URL', (
    tester,
  ) async {
    final pixel = Uint8List.fromList(const [
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
      0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, //
      0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, //
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, //
      0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
    ]);
    var shouldFail = true;
    ImageProvider provider(String _) =>
        shouldFail ? const AssetImage('missing.png') : MemoryImage(pixel);

    final photo = buildPhoto(id: 1);
    Widget buildGrid(int reloadToken) => Scaffold(
      body: SizedBox(
        width: 360,
        child: WsPhotoGrid(
          photos: [photo],
          semanticsPrefix: 'test.photos',
          imageProvider: provider,
          reloadToken: reloadToken,
        ),
      ),
    );

    await pumpAppWidget(tester, buildGrid(0));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.image_outlined), findsOneWidget);

    shouldFail = false;
    await pumpAppWidget(tester, buildGrid(1));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.image_outlined), findsNothing);
  });
}
