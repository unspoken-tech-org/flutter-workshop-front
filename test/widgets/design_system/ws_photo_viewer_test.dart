import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_viewer.dart';

import '../../support/fixtures/service_order_photo_list_fixture.dart';
import '../../support/widget_test_harness.dart';

ImageProvider _noImage(String _) => const AssetImage('missing.png');

class _Host extends StatefulWidget {
  const _Host({required this.photos, required this.onAction});

  final List<ServiceOrderPhoto> photos;
  final void Function(BuildContext, ServiceOrderPhoto) onAction;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late List<ServiceOrderPhoto> photos = widget.photos;
  int closes = 0;

  void setPhotos(List<ServiceOrderPhoto> value) =>
      setState(() => photos = value);

  @override
  Widget build(BuildContext context) {
    return WsPhotoViewer(
      photos: orderPhotosForDisplay(photos),
      initialPhotoId: 102,
      semanticsPrefix: 'v',
      imageProvider: _noImage,
      onClose: () => setState(() => closes++),
      actions: [
        WsPhotoViewerAction(
          label: 'Ação',
          icon: Icons.share,
          semanticsIdentifier: 'v.action',
          onPressed: widget.onAction,
        ),
      ],
    );
  }
}

void main() {
  testWidgets('abre na foto pedida, navega pelas setas e passa a foto atual', (
    tester,
  ) async {
    final pressed = <int>[];
    await pumpAppWidget(
      tester,
      _Host(
        photos: samplePhotos(count: 4),
        onAction: (_, p) => pressed.add(p.id),
      ),
      surfaceSize: const Size(1280, 900),
    );
    await tester.pumpAndSettle();

    expect(find.text('Entrada · 2 de 4'), findsOneWidget);
    await tester.tap(find.bySemanticsIdentifier('v.next'));
    await tester.pumpAndSettle();
    expect(find.text('Entrada · 3 de 4'), findsOneWidget);

    await tester.tap(find.bySemanticsIdentifier('v.action'));
    expect(pressed, [103]);
  });

  testWidgets('foto atual removida: vai para a vizinha; sem fotos fecha', (
    tester,
  ) async {
    await pumpAppWidget(
      tester,
      _Host(photos: samplePhotos(count: 3), onAction: (_, _) {}),
      surfaceSize: const Size(1280, 900),
    );
    await tester.pumpAndSettle();
    final state = tester.state<_HostState>(find.byType(_Host));

    // Mesma foto em outro objeto e outra posição: continua nela (pelo id).
    state.setPhotos([
      buildPhoto(id: 100, createdAt: DateTime.utc(2000)),
      ...samplePhotos(count: 3),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Entrada · 3 de 4'), findsOneWidget);

    state.setPhotos(state.photos.where((p) => p.id != 102).toList());
    await tester.pumpAndSettle();
    expect(find.text('Entrada · 3 de 3'), findsOneWidget);

    state.setPhotos([]);
    await tester.pumpAndSettle();
    expect(state.closes, 1);
  });

  testWidgets('showNotice mostra o aviso com ação e some sozinho', (
    tester,
  ) async {
    var opened = false;
    await pumpAppWidget(
      tester,
      _Host(
        photos: samplePhotos(count: 2),
        onAction: (context, _) => WsPhotoViewer.showNotice(
          context,
          WsPhotoViewerNotice(
            text: 'Salvo em /tmp/a.webp',
            actionLabel: 'Abrir pasta',
            onAction: () => opened = true,
          ),
        ),
      ),
      surfaceSize: const Size(1280, 900),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsIdentifier('v.action'));
    await tester.pump();
    expect(find.text('Salvo em /tmp/a.webp'), findsOneWidget);
    await tester.tap(find.text('Abrir pasta'));
    expect(opened, isTrue);

    await tester.pump(const Duration(seconds: 7));
    expect(find.text('Salvo em /tmp/a.webp'), findsNothing);
  });
}
