import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_accordion.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_section.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';
import 'package:flutter_workshop_front/widgets/shimmer_container.dart';
import 'package:provider/provider.dart';

import '../../../../support/fakes/fake_service_order_photo_repository.dart';
import '../../../../support/fixtures/service_order_photo_list_fixture.dart';
import '../../../../support/widget_test_harness.dart';

/// PNG 1x1 transparente (sem rede nos testes).
final _pixel = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, //
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, //
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

ImageProvider _memoryImage(String _) => MemoryImage(_pixel);

OrderPhotosInfo _info({String? closedLabel}) => OrderPhotosInfo(
  orderId: 1234,
  title: 'OS #1234 · Televisor Samsung · UN50',
  closedLabel: closedLabel,
  technicianIdByName: (_) => 3,
);

FakeServiceOrderPhotoRepository _repoWith(
  List<ServiceOrderPhoto> items, {
  List<PhotoDeletion> deletions = const [],
}) => FakeServiceOrderPhotoRepository(
  list: buildPhotoList(items: items, deletions: deletions),
);

Finder _id(String id) => find.bySemanticsIdentifier('orderDetails.photos.$id');

Future<void> _pump(
  WidgetTester tester, {
  required FakeServiceOrderPhotoRepository repo,
  OrderPhotosInfo? info,
  bool initiallyExpanded = false,
  VoidCallback? onTakePhoto,
  VoidCallback? onStartSelection,
  double spacerAbove = 0,
}) async {
  await pumpAppWidget(
    tester,
    Provider<ServiceOrderPhotoRepository>.value(
      value: repo,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: spacerAbove),
              OrderPhotosAccordion(
                info: info ?? _info(),
                initiallyExpanded: initiallyExpanded,
                onTakePhoto: onTakePhoto,
                onStartSelection: onStartSelection,
                imageProvider: _memoryImage,
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      ),
    ),
    surfaceSize: const Size(390, 844),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _toggle(WidgetTester tester) async {
  await tester.tap(find.text('Fotos'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  group('acordeão', () {
    testWidgets('recolhido por padrão, com o contador n/8 no cabeçalho', (
      tester,
    ) async {
      await _pump(tester, repo: _repoWith(samplePhotos()));

      expect(find.text('6/8'), findsOneWidget);
      expect(find.byType(WsPhotoGrid), findsNothing);
      expect(find.byIcon(Icons.expand_more), findsOneWidget);
    });

    testWidgets('toque no cabeçalho abre e fecha a grade de 3 colunas', (
      tester,
    ) async {
      await _pump(tester, repo: _repoWith(samplePhotos()));

      await _toggle(tester);
      final grid = tester.widget<WsPhotoGrid>(find.byType(WsPhotoGrid));
      expect(grid.columns, 3);
      expect(find.byIcon(Icons.expand_less), findsOneWidget);

      await _toggle(tester);
      expect(find.byType(WsPhotoGrid), findsNothing);
    });

    testWidgets('initiallyExpanded abre e rola até a seção', (tester) async {
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
        spacerAbove: 1500,
      );

      expect(find.byType(WsPhotoGrid), findsOneWidget);
      final header = tester.getRect(_id('toggle'));
      expect(header.top, greaterThanOrEqualTo(0));
      expect(header.bottom, lessThanOrEqualTo(844));
    });

    testWidgets('recolhido e carregando: shimmer no lugar do contador', (
      tester,
    ) async {
      final pending = Completer<Result<Conditional<ServiceOrderPhotoList>>>();
      final repo = FakeServiceOrderPhotoRepository()
        ..onList = (_, _) => pending.future;
      await _pump(tester, repo: repo);

      expect(find.byType(ShimmerContainer), findsOneWidget);
      expect(_id('counter'), findsNothing);

      // Abrir e fechar durante a carga não refaz a leitura.
      await _toggle(tester);
      expect(find.byType(WsPhotoGridSkeleton), findsOneWidget);
      await _toggle(tester);
      await _toggle(tester);

      pending.complete(
        Ok(Modified(buildPhotoList(items: samplePhotos()), 'e')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('6/8'), findsOneWidget);
      expect(find.byType(WsPhotoGrid), findsOneWidget);
      expect(repo.listCalls, hasLength(1));
    });

    testWidgets('erro: aberto mostra "Tentar de novo" e recarrega', (
      tester,
    ) async {
      var fail = true;
      final repo = FakeServiceOrderPhotoRepository();
      final ok = repo.onList;
      repo.onList = (orderId, etag) {
        if (!fail) return ok(orderId, etag);
        return Future.value(const Err(NetworkFailure()));
      };
      await _pump(tester, repo: repo, initiallyExpanded: true);

      expect(_id('retry'), findsOneWidget);
      fail = false;
      await tester.tap(_id('retry'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(_id('empty'), findsOneWidget);
    });
  });

  group('polling só aberto e visível', () {
    testWidgets('recolhido não relê; aberto relê; fechado para', (
      tester,
    ) async {
      final repo = _repoWith(samplePhotos());
      await _pump(tester, repo: repo);
      expect(repo.listCalls, hasLength(1));

      await tester.pump(const Duration(seconds: 35));
      expect(repo.listCalls, hasLength(1));

      await _toggle(tester);
      await tester.pump(const Duration(seconds: 10));
      expect(repo.listCalls, hasLength(2));

      await _toggle(tester);
      await tester.pump(const Duration(seconds: 35));
      expect(repo.listCalls, hasLength(2));
    });

    testWidgets('aberto fora da tela não relê', (tester) async {
      final repo = _repoWith(samplePhotos());
      await _pump(tester, repo: repo, spacerAbove: 1500);
      // Abre sem rolar: o initiallyExpanded rolaria, então abre pelo estado.
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -1400),
      );
      await tester.pump();
      await _toggle(tester);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 1400),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final calls = repo.listCalls.length;

      await tester.pump(const Duration(seconds: 35));
      expect(repo.listCalls, hasLength(calls));
    });
  });

  group('encaixes da WORKS-116/117', () {
    testWidgets('sem callbacks: sem atalho da câmera, Tirar foto nem seleção', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
      );

      expect(_id('cameraShortcut'), findsNothing);
      expect(_id('takePhoto'), findsNothing);
      expect(_id('select'), findsNothing);
    });

    testWidgets('com callbacks: atalho e Tirar foto chamam a captura', (
      tester,
    ) async {
      var takes = 0;
      var selections = 0;
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        onTakePhoto: () => takes++,
        onStartSelection: () => selections++,
      );

      // Recolhido: atalho sim, seleção não.
      expect(_id('select'), findsNothing);
      await tester.tap(_id('cameraShortcut'));
      expect(takes, 1);
      expect(find.byType(WsPhotoGrid), findsNothing);

      await _toggle(tester);
      await tester.tap(_id('takePhoto'));
      await tester.tap(_id('select'));
      expect(takes, 2);
      expect(selections, 1);
    });

    testWidgets('OS encerrada: sem atalho e sem Tirar foto, só a galeria', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        info: _info(closedLabel: 'OS entregue'),
        initiallyExpanded: true,
        onTakePhoto: () {},
      );

      expect(_id('cameraShortcut'), findsNothing);
      expect(_id('takePhoto'), findsNothing);
      expect(find.byType(WsPhotoGrid), findsOneWidget);
      expect(
        find.text(
          'OS entregue: só é possível ver, compartilhar e excluir fotos.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('8/8: atalho e Tirar foto desabilitados, com aviso', (
      tester,
    ) async {
      var takes = 0;
      await _pump(
        tester,
        repo: _repoWith(samplePhotos(count: 8)),
        initiallyExpanded: true,
        onTakePhoto: () => takes++,
      );

      final shortcut = tester.widget<IconButton>(
        find.descendant(
          of: _id('cameraShortcut'),
          matching: find.byType(IconButton),
        ),
      );
      expect(shortcut.onPressed, isNull);
      expect(find.text('Tirar foto (8/8)'), findsOneWidget);
      await tester.tap(_id('takePhoto'));
      expect(takes, 0);
      expect(_id('limitNotice'), findsOneWidget);
    });

    testWidgets('vazio com captura: convite para Tirar foto, sem QR', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: _repoWith(const []),
        initiallyExpanded: true,
        onTakePhoto: () {},
      );

      expect(_id('empty'), findsOneWidget);
      expect(find.textContaining('Toque em Tirar foto'), findsOneWidget);
      expect(_id('qr'), findsNothing);
      expect(find.textContaining('Escaneie o QR'), findsNothing);
    });
  });

  testWidgets('mobile: sem "Fotos excluídas" e sem QR', (tester) async {
    await _pump(
      tester,
      repo: _repoWith(samplePhotos(), deletions: [buildDeletion()]),
      initiallyExpanded: true,
    );

    expect(_id('deletedToggle'), findsNothing);
    expect(find.textContaining('Fotos excluídas'), findsNothing);
    expect(_id('qr'), findsNothing);
  });

  testWidgets('miniatura abre o visualizador sem ações', (tester) async {
    await _pump(
      tester,
      repo: _repoWith(samplePhotos()),
      initiallyExpanded: true,
    );

    await tester.tap(_id('photo.101'));
    await tester.pumpAndSettle();

    expect(_id('viewer.download'), findsNothing);
    expect(_id('viewer.delete'), findsNothing);
    expect(find.textContaining('1 de 6'), findsWidgets);
  });
}
