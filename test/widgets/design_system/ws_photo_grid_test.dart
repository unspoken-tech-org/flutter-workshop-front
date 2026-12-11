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
}
