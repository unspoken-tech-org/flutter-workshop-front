import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/photo_download.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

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

const _technicianIds = {'Carlos': 3, 'Rafael': 4};

OrderPhotosInfo _info({String? closedLabel}) => OrderPhotosInfo(
  orderId: 1234,
  title: 'OS #1234 · Televisor Samsung · UN50',
  closedLabel: closedLabel,
  technicians: _technicianIds.keys.toList(),
  defaultTechnicianName: 'Carlos',
  technicianIdByName: (name) => _technicianIds[name],
);

class _FakeDownloader implements PhotoDownloader {
  final downloads = <(int, String)>[];

  @override
  Future<PhotoDownloadResult> download(
    ServiceOrderPhoto photo, {
    required String fallbackName,
  }) async {
    downloads.add((photo.id, fallbackName));
    return const PhotoSaved(
      path: '/home/u/Downloads/OS-1234-DEFEITO-1.webp',
      directory: '/home/u/Downloads',
    );
  }

  @override
  Future<bool> openFolder(String directory) async => true;
}

Future<void> _pump(
  WidgetTester tester, {
  required FakeServiceOrderPhotoRepository repo,
  OrderPhotosInfo? info,
  OrderPhotosController? controller,
  PhotoDownloader? downloader,
  double spacerAbove = 0,
}) async {
  await pumpAppWidget(
    tester,
    Provider<ServiceOrderPhotoRepository>.value(
      value: repo,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: spacerAbove),
              SizedBox(
                width: 380,
                child: OrderPhotosScope(
                  info: info ?? _info(),
                  controller: controller,
                  downloader: downloader ?? _FakeDownloader(),
                  imageProvider: _memoryImage,
                  child: const OrderPhotosCard(),
                ),
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      ),
    ),
    surfaceSize: const Size(1280, 900),
    scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
  );
  await tester.pump();
}

FakeServiceOrderPhotoRepository _repoWith(
  List<ServiceOrderPhoto> items, {
  List<PhotoDeletion> deletions = const [],
}) => FakeServiceOrderPhotoRepository(
  list: buildPhotoList(items: items, deletions: deletions),
);

Finder _id(String id) => find.bySemanticsIdentifier('orderDetails.photos.$id');

void main() {
  group('estados', () {
    testWidgets('carregando: shimmer nas miniaturas, sem contador', (
      tester,
    ) async {
      final pending = Completer<Result<Conditional<ServiceOrderPhotoList>>>();
      final repo = FakeServiceOrderPhotoRepository()
        ..onList = (_, _) => pending.future;
      await _pump(tester, repo: repo);

      expect(find.byType(WsPhotoGridSkeleton), findsOneWidget);
      expect(_id('counter'), findsNothing);

      pending.complete(Ok(Modified(buildPhotoList(), null)));
      await tester.pump();
      expect(find.byType(WsPhotoGridSkeleton), findsNothing);
    });

    testWidgets('erro com "Tentar de novo" recarrega', (tester) async {
      final repo = FakeServiceOrderPhotoRepository()
        ..onList = (_, _) async => const Err(NetworkFailure());
      await _pump(tester, repo: repo);

      expect(find.text('Não foi possível carregar as fotos.'), findsOneWidget);

      repo.onList = (_, _) async =>
          Ok(Modified(buildPhotoList(items: samplePhotos(count: 2)), '"v1"'));
      await tester.tap(_id('retry'));
      await tester.pump();

      expect(find.text('Não foi possível carregar as fotos.'), findsNothing);
      expect(_id('photo.101'), findsOneWidget);
      expect(repo.listCalls, hasLength(2));
    });

    testWidgets('vazio: "Nenhuma foto ainda", QR inline na seção e sem botão', (
      tester,
    ) async {
      await _pump(tester, repo: _repoWith(const []));

      expect(find.text('Nenhuma foto ainda'), findsOneWidget);
      expect(_id('qrCode'), findsOneWidget);
      expect(find.text('workshop://os/1234'), findsOneWidget);
      expect(_id('qr'), findsNothing);
      expect(find.text('0/8'), findsOneWidget);
    });

    testWidgets('com pelo menos uma foto o botão de QR aparece', (
      tester,
    ) async {
      await _pump(tester, repo: _repoWith(samplePhotos(count: 1)));

      expect(_id('qr'), findsOneWidget);
      expect(find.text('Tirar fotos no celular'), findsOneWidget);
    });

    testWidgets('com fotos: agrupa Entrada → Defeito → Pronto', (tester) async {
      // Lista da API fora de ordem: a grade reagrupa.
      final photos = samplePhotos().reversed.toList();
      await _pump(tester, repo: _repoWith(photos));

      expect(find.text('6/8'), findsOneWidget);
      final entrada = tester.getTopLeft(find.text('ENTRADA')).dy;
      final defeito = tester.getTopLeft(find.text('DEFEITO')).dy;
      final pronto = tester.getTopLeft(find.text('PRONTO')).dy;
      expect(entrada < defeito && defeito < pronto, isTrue);
      expect(find.text('(3)'), findsOneWidget);
      expect(find.text('(2)'), findsOneWidget);
      expect(find.text('(1)'), findsOneWidget);
      for (final id in [101, 102, 103, 104, 105, 106]) {
        expect(_id('photo.$id'), findsOneWidget);
      }
      // Fotos de Defeito ficam abaixo do rótulo DEFEITO e acima de PRONTO.
      final p104 = tester.getTopLeft(_id('photo.104')).dy;
      expect(p104 > defeito && p104 < pronto, isTrue);
    });

    testWidgets('8/8: contador no limite, aviso e QR desabilitado', (
      tester,
    ) async {
      await _pump(tester, repo: _repoWith(samplePhotos(count: 8)));

      expect(find.text('8/8'), findsWidgets);
      expect(_id('limitNotice'), findsOneWidget);
      final button = tester.widget<OutlinedButton>(
        find.descendant(of: _id('qr'), matching: find.byType(OutlinedButton)),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('OS entregue: sem QR, galeria visível, viewer com ações', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        info: _info(closedLabel: 'OS entregue'),
      );

      expect(_id('qr'), findsNothing);
      expect(
        find.text(
          'OS entregue: não é possível adicionar fotos. '
          'A galeria continua disponível.',
        ),
        findsOneWidget,
      );
      expect(_id('photo.101'), findsOneWidget);

      await tester.tap(_id('photo.101'));
      await tester.pumpAndSettle();
      expect(_id('viewer.download'), findsOneWidget);
      expect(_id('viewer.delete'), findsOneWidget);
    });
  });

  testWidgets('OS muda para Entregue com a seção montada: QR some na hora', (
    tester,
  ) async {
    final repo = _repoWith(samplePhotos());
    await _pump(tester, repo: repo);
    expect(_id('qr'), findsOneWidget);
    expect(_id('closedNotice'), findsNothing);

    await _pump(
      tester,
      repo: repo,
      info: _info(closedLabel: 'OS entregue'),
    );

    expect(_id('qr'), findsNothing);
    expect(_id('closedNotice'), findsOneWidget);
    expect(_id('photo.101'), findsOneWidget);
    // Mesma seção: não recarregou a lista.
    expect(repo.listCalls, hasLength(1));
  });

  testWidgets('QR abre o diálogo com workshop://os/{id}', (tester) async {
    await _pump(tester, repo: _repoWith(samplePhotos()));

    await tester.tap(_id('qr'));
    await tester.pumpAndSettle();

    expect(find.text('Tirar fotos no celular'), findsWidgets);
    final qr = tester.widget<QrImageView>(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(QrImageView),
      ),
    );
    // O QR codifica o mesmo texto que expõe na semântica.
    expect(qr.semanticsLabel, 'workshop://os/1234');
    expect(find.textContaining('(6/8 usadas)'), findsOneWidget);
  });

  group('excluir', () {
    Future<void> openDelete(WidgetTester tester, int photoId) async {
      await tester.tap(_id('photo.$photoId'));
      await tester.pumpAndSettle();
      await tester.tap(_id('viewer.delete'));
      await tester.pumpAndSettle();
    }

    testWidgets('técnico da OS pré-preenchido, editável; relê a lista', (
      tester,
    ) async {
      final repo = _repoWith(samplePhotos());
      await _pump(tester, repo: repo);
      await openDelete(tester, 104);

      expect(find.text('Excluir foto?'), findsOneWidget);
      final field = find.bySemanticsIdentifier(
        'orderDetails.photos.deleteDialog.technician',
      );
      expect(
        find.descendant(of: field, matching: find.text('Carlos')),
        findsOneWidget,
      );

      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsIdentifier(
          'orderDetails.photos.deleteDialog.technician.Rafael',
        ),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      repo.onList = (_, _) async => Ok(
        Modified(
          buildPhotoList(
            items: samplePhotos().where((p) => p.id != 104).toList(),
            deletions: [buildDeletion()],
          ),
          '"v2"',
        ),
      );
      await tester.tap(_id('deleteDialog.confirm'));
      await tester.pumpAndSettle();

      expect(repo.deleteCalls.single, (photoId: 104, technicianId: 4));
      expect(repo.listCalls.last, isNull);
      // Viewer segue na vizinha (agora "4 de 5", a outra de Defeito).
      expect(find.text('Defeito · 4 de 5'), findsOneWidget);

      await tester.tap(_id('viewer.close'));
      await tester.pumpAndSettle();
      expect(_id('photo.104'), findsNothing);
      expect(find.text('5/8'), findsOneWidget);
      expect(find.text('Fotos excluídas (1)'), findsOneWidget);
      SnackBarUtil().hideCurrent();
    });

    testWidgets('falha mantém a foto e mostra a mensagem', (tester) async {
      final repo = _repoWith(samplePhotos())
        ..onDelete = (_, _, _) async => const Err(
          ConflictFailure(
            message: 'x',
            code: 'service-order.closed',
            statusCode: 409,
          ),
        );
      await _pump(tester, repo: repo);
      await openDelete(tester, 101);

      await tester.tap(_id('deleteDialog.confirm'));
      await tester.pumpAndSettle();

      expect(repo.deleteCalls.single, (photoId: 101, technicianId: 3));
      expect(
        find.text('Esta OS está encerrada e não aceita fotos novas.'),
        findsOneWidget,
      );
      expect(find.text('Entrada · 1 de 6'), findsOneWidget);
      await tester.tap(_id('viewer.close'));
      await tester.pumpAndSettle();
      expect(_id('photo.101'), findsOneWidget);
      SnackBarUtil().hideCurrent();
    });
  });

  testWidgets('Baixar avisa onde salvou, com "Abrir pasta"', (tester) async {
    final downloader = _FakeDownloader();
    await _pump(
      tester,
      repo: _repoWith(samplePhotos()),
      downloader: downloader,
    );

    await tester.tap(_id('photo.104'));
    await tester.pumpAndSettle();
    await tester.tap(_id('viewer.download'));
    await tester.pump();

    expect(downloader.downloads.single, (104, 'OS-1234-DEFEITO-1.webp'));
    expect(
      find.text('Salvo em /home/u/Downloads/OS-1234-DEFEITO-1.webp'),
      findsOneWidget,
    );
    expect(_id('viewer.openFolder'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    expect(_id('viewer.openFolder'), findsNothing);
  });

  group('Fotos excluídas', () {
    testWidgets('some sem exclusões', (tester) async {
      await _pump(tester, repo: _repoWith(samplePhotos()));
      expect(_id('deletedToggle'), findsNothing);
    });

    testWidgets('recolhida por padrão e expande', (tester) async {
      await _pump(
        tester,
        repo: _repoWith(
          samplePhotos(),
          deletions: [
            buildDeletion(),
            buildDeletion(
              category: PhotoCategory.entrada,
              technicianName: null,
            ),
          ],
        ),
      );

      expect(find.text('Fotos excluídas (2)'), findsOneWidget);
      expect(find.textContaining('excluída por Rafael'), findsNothing);

      await tester.tap(_id('deletedToggle'));
      await tester.pump();

      expect(find.textContaining('excluída por Rafael'), findsOneWidget);
      expect(find.textContaining(' · excluída · '), findsOneWidget);
    });
  });

  group('polling só com a seção visível', () {
    testWidgets('fora da tela não relê; ao rolar até ela, relê', (
      tester,
    ) async {
      final repo = _repoWith(samplePhotos())
        ..onList = (_, _) async =>
            Ok(Modified(buildPhotoList(items: samplePhotos()), '"v1"'));
      await _pump(tester, repo: repo, spacerAbove: 1500);
      expect(repo.listCalls, hasLength(1));

      await tester.pump(const Duration(seconds: 30));
      expect(repo.listCalls, hasLength(1));

      await tester.scrollUntilVisible(
        _id('photo.101'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      expect(repo.listCalls, hasLength(2));

      await tester.drag(find.byType(Scrollable).first, const Offset(0, 1500));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 30));
      expect(repo.listCalls, hasLength(2));
    });

    testWidgets('sair da árvore para o timer', (tester) async {
      final repo = _repoWith(samplePhotos());
      final controller = OrderPhotosController(
        orderId: 1234,
        repository: repo,
        clock: DateTime.now,
      );
      await _pump(tester, repo: repo, controller: controller);
      expect(controller.isPolling, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(controller.isPolling, isFalse);
      await tester.pump(const Duration(seconds: 30));
      expect(repo.listCalls, hasLength(1));
      controller.dispose();
    });

    testWidgets(
      'minimizar para o polling; voltar relê na hora sem If-None-Match',
      (tester) async {
        final repo = _repoWith(samplePhotos());
        final controller = OrderPhotosController(
          orderId: 1234,
          repository: repo,
          clock: DateTime.now,
        );
        await _pump(tester, repo: repo, controller: controller);
        expect(controller.isPolling, isTrue);
        expect(repo.listCalls, [null]);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(controller.isPolling, isFalse);

        await tester.pump(const Duration(seconds: 30));
        expect(repo.listCalls, [null]);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(controller.isPolling, isTrue);
        expect(repo.listCalls, [null, null]);
        expect(controller.imageReloadToken, 1);

        await tester.pumpWidget(const SizedBox.shrink());
        controller.dispose();
      },
    );
  });
}
