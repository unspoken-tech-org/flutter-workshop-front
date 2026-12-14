import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/http/api_client.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/order_photo_uploads_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_picker.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_accordion.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/photo_share.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';
import 'package:flutter_workshop_front/widgets/shimmer_container.dart';
import 'package:provider/provider.dart';

import '../../../../support/fakes/fake_photo_capture.dart';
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

/// Fake do download + menu: registra nomes e caminhos; [downloadGate]
/// segura o download até ser completado.
class _FakeSharer implements PhotoSharer {
  final downloads = <List<String>>[];
  final shares = <List<String>>[];
  bool fail = false;
  Object? shareError;
  Completer<void>? downloadGate;

  @override
  Future<List<String>?> download(List<PhotoShareItem> items) async {
    downloads.add([for (final i in items) i.filename]);
    await downloadGate?.future;
    if (fail) return null;
    return [for (final i in items) '/tmp/share/${i.filename}'];
  }

  @override
  Future<void> share(List<String> paths) async {
    if (shareError case final e?) throw e;
    shares.add(paths);
  }
}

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
  PhotoSharer? sharer,
  OrderPhotoUploadsController? uploads,
  double spacerAbove = 0,
  double width = 390,
  TextScaler? textScaler,
}) async {
  await pumpAppWidget(
    tester,
    Provider<ServiceOrderPhotoRepository>.value(
      value: repo,
      child: Scaffold(
        body: SingleChildScrollView(
          // Mesmo recuo da página de detalhe nas larguras de celular.
          padding: width < 390 ? const EdgeInsets.all(20) : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: spacerAbove),
              OrderPhotosAccordion(
                info: info ?? _info(),
                initiallyExpanded: initiallyExpanded,
                onTakePhoto: onTakePhoto,
                sharer: sharer ?? _FakeSharer(),
                uploads: uploads,
                imageProvider: _memoryImage,
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      ),
    ),
    surfaceSize: Size(width, 844),
    textScaler: textScaler,
    scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Envios reais sobre os fakes; o PUT da foto `41` fica em [put] e o da
/// `42` falha (rede).
OrderPhotoUploadsController _uploads(
  FakeServiceOrderPhotoRepository repo,
  Completer<Result<void>> put,
) {
  var nextId = 41;
  var localIds = 0;
  repo.onCreateIntent = (_, _) async {
    final id = nextId++;
    return Ok(
      PhotoUploadIntent(
        photoId: id,
        uploadUrl: 'up/$id',
        thumbnailUploadUrl: 'thumb/$id',
        requiredHeaders: const {},
        expiresAt: DateTime.utc(2100),
      ),
    );
  };
  repo.onUpload = (url, _, _) {
    if (url == 'up/41') return put.future;
    if (url == 'up/42') {
      return Future.value(const Err<void>(NetworkFailure()));
    }
    return Future.value(const Ok(null));
  };
  repo.onConfirm = (id) async => Ok(buildPhoto(id: id));
  final controller = OrderPhotoUploadsController(
    orderId: 1234,
    repository: repo,
    capture: PhotoCapture(
      picker: FakePhotoPicker(),
      compressor: PhotoCompressor(FakePhotoImageEncoder()),
    ),
    clock: () => DateTime.utc(2026, 12, 11),
    localIdGenerator: () => 'local-${++localIds}',
  );
  addTearDown(controller.dispose);
  return controller;
}

Future<void> _capture(
  WidgetTester tester,
  OrderPhotoUploadsController uploads,
  PhotoCategory category,
) async {
  unawaited(
    uploads.capture(
      source: PhotoSource.camera,
      category: category,
      technicianId: 3,
    ),
  );
  await tester.pump();
  await tester.pump();
  // Fim do AnimatedSize do corpo do acordeão.
  await tester.pump(const Duration(milliseconds: 300));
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
    testWidgets('sem onTakePhoto: sem câmera nem Tirar foto; seleção sim', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
      );

      expect(_id('cameraShortcut'), findsNothing);
      expect(_id('takePhoto'), findsNothing);
      expect(_id('select'), findsOneWidget);
    });

    testWidgets('com callbacks: atalho e Tirar foto chamam a captura', (
      tester,
    ) async {
      var takes = 0;
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        onTakePhoto: () => takes++,
      );

      // Recolhido: atalho sim, seleção não.
      expect(_id('select'), findsNothing);
      await tester.tap(_id('cameraShortcut'));
      expect(takes, 1);
      expect(find.byType(WsPhotoGrid), findsNothing);

      await _toggle(tester);
      await tester.tap(_id('takePhoto'));
      expect(takes, 2);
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

  group('captura (WORKS-116)', () {
    testWidgets('erro ao carregar: "Tirar foto" continua abaixo do erro', (
      tester,
    ) async {
      var takes = 0;
      final repo = FakeServiceOrderPhotoRepository()
        ..onList = (_, _) => Future.value(const Err(NetworkFailure()));
      await _pump(
        tester,
        repo: repo,
        initiallyExpanded: true,
        onTakePhoto: () => takes++,
      );

      expect(_id('retry'), findsOneWidget);
      expect(_id('takePhoto'), findsOneWidget);
      expect(
        tester.getRect(_id('takePhoto')).top,
        greaterThan(tester.getRect(_id('retry')).bottom),
      );
      await tester.tap(_id('takePhoto'));
      expect(takes, 1);
    });

    testWidgets('envios na grade: enviando e falha, com aviso e ações', (
      tester,
    ) async {
      final repo = _repoWith(samplePhotos());
      final put = Completer<Result<void>>();
      final uploads = _uploads(repo, put);
      await _pump(
        tester,
        repo: repo,
        initiallyExpanded: true,
        onTakePhoto: () {},
        uploads: uploads,
      );

      await _capture(tester, uploads, PhotoCategory.defeito);
      await _capture(tester, uploads, PhotoCategory.pronto);
      await tester.pump();

      expect(_id('upload.1'), findsOneWidget);
      expect(find.textContaining('Enviando'), findsOneWidget);
      expect(find.text('Falha no envio'), findsOneWidget);
      expect(_id('uploadFailedNotice'), findsOneWidget);
      expect(find.text('8/8'), findsOneWidget, reason: '6 fotos + 2 envios');
      final shortcut = tester.widget<IconButton>(
        find.descendant(
          of: _id('cameraShortcut'),
          matching: find.byType(IconButton),
        ),
      );
      expect(shortcut.onPressed, isNull, reason: 'envios ocupam vaga');

      await tester.ensureVisible(_id('upload.2.discard'));
      await tester.pump();
      await tester.tap(_id('upload.2.discard'));
      await tester.pump();
      expect(_id('upload.2'), findsNothing);
      expect(repo.deleteCalls.single.photoId, 42);
      expect(find.text('7/8'), findsOneWidget);

      put.complete(const Ok(null));
      await tester.pump();
      await tester.pump();
      expect(find.text('Falha no envio'), findsNothing);
    });

    testWidgets('Tentar de novo na miniatura reenvia a foto', (tester) async {
      final repo = _repoWith(const []);
      final uploads = _uploads(repo, Completer());
      // Só o envio 42 (falha de rede); o "41" nunca é criado.
      repo.onCreateIntent = (_, _) async => Ok(
        PhotoUploadIntent(
          photoId: 42,
          uploadUrl: 'up/42',
          thumbnailUploadUrl: 'thumb/42',
          requiredHeaders: const {},
          expiresAt: DateTime.utc(2100),
        ),
      );
      await _pump(
        tester,
        repo: repo,
        initiallyExpanded: true,
        onTakePhoto: () {},
        uploads: uploads,
      );
      await _capture(tester, uploads, PhotoCategory.entrada);
      await tester.pump();
      expect(_id('upload.1.retry'), findsOneWidget);
      expect(_id('empty'), findsNothing);

      repo.onUpload = (_, _, _) async => const Ok(null);
      repo.onConfirm = (id) async {
        final photo = buildPhoto(id: id);
        repo.onList = (_, _) async =>
            Ok(Modified(buildPhotoList(items: [photo]), '"v2"'));
        return Ok(photo);
      };
      repo.calls.clear();
      await tester.ensureVisible(_id('upload.1.retry'));
      await tester.tap(_id('upload.1.retry'));
      await tester.pump();
      await tester.pump();

      expect(repo.calls.first, 'put:up/42');
      expect(_id('upload.1'), findsNothing);
      expect(_id('photo.42'), findsOneWidget);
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

  group('visualizador no celular', () {
    Future<void> openViewer(WidgetTester tester, int photoId) async {
      await tester.tap(_id('photo.$photoId'));
      await tester.pumpAndSettle();
    }

    testWidgets('tem Compartilhar e Excluir, sem Baixar', (tester) async {
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
      );
      await openViewer(tester, 101);

      expect(_id('viewer.share'), findsOneWidget);
      expect(_id('viewer.delete'), findsOneWidget);
      expect(_id('viewer.download'), findsNothing);
      expect(find.textContaining('1 de 6'), findsWidgets);
    });

    testWidgets('OS encerrada: Compartilhar e Excluir continuam', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        info: _info(closedLabel: 'OS entregue'),
        initiallyExpanded: true,
      );
      await openViewer(tester, 101);

      expect(_id('viewer.share'), findsOneWidget);
      expect(_id('viewer.delete'), findsOneWidget);
    });

    testWidgets('Compartilhar baixa com o nome da API e abre o menu', (
      tester,
    ) async {
      final sharer = _FakeSharer();
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
        sharer: sharer,
      );
      // 105: segunda foto de Defeito.
      await openViewer(tester, 105);
      await tester.tap(_id('viewer.share'));
      await tester.pumpAndSettle();

      expect(sharer.downloads.single, ['OS-1234-DEFEITO-2.webp']);
      expect(sharer.shares.single, ['/tmp/share/OS-1234-DEFEITO-2.webp']);
    });

    testWidgets('toque duplo compartilha uma vez e o botão volta', (
      tester,
    ) async {
      final sharer = _FakeSharer()..downloadGate = Completer<void>();
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
        sharer: sharer,
      );
      await openViewer(tester, 101);

      await tester.tap(_id('viewer.share'));
      await tester.pump();
      expect(find.text('Preparando…'), findsOneWidget);
      await tester.tap(_id('viewer.share'), warnIfMissed: false);
      await tester.pump();

      sharer.downloadGate!.complete();
      await tester.pumpAndSettle();

      expect(sharer.downloads, hasLength(1));
      expect(sharer.shares, hasLength(1));
      expect(find.text('Compartilhar'), findsOneWidget);
    });

    testWidgets('download falho: aviso em pt-BR, visualizador fica aberto', (
      tester,
    ) async {
      final sharer = _FakeSharer()..fail = true;
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
        sharer: sharer,
      );
      await openViewer(tester, 101);
      await tester.tap(_id('viewer.share'));
      await tester.pump();

      expect(find.text(photoShareErrorText), findsOneWidget);
      expect(sharer.shares, isEmpty);
      expect(_id('viewer.close'), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
    });

    testWidgets('erro do menu: aviso em pt-BR, visualizador fica aberto', (
      tester,
    ) async {
      final sharer = _FakeSharer()..shareError = StateError('plugin');
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
        sharer: sharer,
      );
      await openViewer(tester, 101);
      await tester.tap(_id('viewer.share'));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text(photoShareErrorText), findsOneWidget);
      expect(_id('viewer.close'), findsOneWidget);
      expect(find.text('Compartilhar'), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
    });

    testWidgets('Excluir: técnico da OS pré-preenchido, avança na lista', (
      tester,
    ) async {
      final repo = _repoWith(samplePhotos());
      await _pump(tester, repo: repo, initiallyExpanded: true);
      await openViewer(tester, 104);
      await tester.tap(_id('viewer.delete'));
      await tester.pumpAndSettle();

      final field = _id('deleteDialog.technician');
      expect(
        find.descendant(of: field, matching: find.text('Carlos')),
        findsOneWidget,
      );
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.tap(
        _id('deleteDialog.technician.Rafael'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      repo.onList = (_, _) async => Ok(
        Modified(
          buildPhotoList(
            items: samplePhotos().where((p) => p.id != 104).toList(),
          ),
          '"v2"',
        ),
      );
      await tester.tap(_id('deleteDialog.confirm'));
      await tester.pumpAndSettle();

      expect(repo.deleteCalls.single, (photoId: 104, technicianId: 4));
      expect(find.text('Defeito · 4 de 5'), findsOneWidget);
      SnackBarUtil().hideCurrent();
    });

    testWidgets('Excluir a última foto fecha o visualizador', (tester) async {
      final only = samplePhotos(count: 1);
      final repo = _repoWith(only);
      await _pump(tester, repo: repo, initiallyExpanded: true);
      await openViewer(tester, 101);
      repo.onList = (_, _) async =>
          Ok(Modified(buildPhotoList(items: const []), '"v2"'));

      await tester.tap(_id('viewer.delete'));
      await tester.pumpAndSettle();
      await tester.tap(_id('deleteDialog.confirm'));
      await tester.pumpAndSettle();

      expect(repo.deleteCalls.single, (photoId: 101, technicianId: 3));
      expect(_id('viewer.close'), findsNothing);
      expect(_id('empty'), findsOneWidget);
      SnackBarUtil().hideCurrent();
    });

    testWidgets('Excluir falho: a foto fica, com a mensagem', (tester) async {
      final repo = _repoWith(samplePhotos())
        ..onDelete = (_, _, _) async => const Err(NetworkFailure());
      await _pump(tester, repo: repo, initiallyExpanded: true);
      await openViewer(tester, 101);
      await tester.tap(_id('viewer.delete'));
      await tester.pumpAndSettle();
      await tester.tap(_id('deleteDialog.confirm'));
      await tester.pumpAndSettle();

      expect(repo.deleteCalls, hasLength(1));
      expect(find.text('Entrada · 1 de 6'), findsOneWidget);
      SnackBarUtil().hideCurrent();
    });
  });

  group('cabeçalho compacto (WORKS-117)', () {
    for (final width in const [360.0, 390.0]) {
      for (final scale in const [1.0, 1.12, 1.25]) {
        testWidgets(
          'câmera, seleção e seta cabem em ${width.round()} px na escala '
          '$scale',
          (tester) async {
            await _pump(
              tester,
              repo: _repoWith(samplePhotos()),
              initiallyExpanded: true,
              onTakePhoto: () {},
              width: width,
              textScaler: TextScaler.linear(scale),
            );

            expect(_id('cameraShortcut'), findsOneWidget);
            expect(_id('select'), findsOneWidget);
            expect(tester.takeException(), isNull);

            // A área dos botões não encolhe: 36 px cada, na largura toda.
            expect(
              tester.getSize(
                find.descendant(
                  of: _id('cameraShortcut'),
                  matching: find.byType(IconButton),
                ),
              ),
              const Size.square(36),
            );
            expect(
              tester.getSize(
                find.descendant(
                  of: _id('select'),
                  matching: find.byType(IconButton),
                ),
              ),
              const Size.square(36),
            );
            // A linha inteira fica dentro da tela (sem overflow).
            final header = tester.getRect(_id('toggle'));
            expect(header.right, lessThanOrEqualTo(width));
            expect(header.left, greaterThanOrEqualTo(0));
          },
        );
      }
    }

    testWidgets('toque na faixa dos botões não recolhe a seção', (
      tester,
    ) async {
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
        onTakePhoto: () {},
      );
      // Em seleção: recolher a seção apagaria a marcação.
      await tester.tap(_id('select'));
      await tester.pump();
      await tester.tap(_id('photo.101'));
      await tester.pump();
      expect(_id('selectCancel'), findsOneWidget);

      // O vão de 2 px entre o botão de seleção e a câmera.
      final cancel = tester.getRect(_id('selectCancel'));
      final camera = tester.getRect(_id('cameraShortcut'));
      await tester.tapAt(
        Offset((cancel.right + camera.left) / 2, cancel.center.dy),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(WsPhotoGrid), findsOneWidget, reason: 'não recolheu');
      expect(_id('selectCancel'), findsOneWidget, reason: 'segue marcando');
      expect(find.text('1 selecionada'), findsOneWidget);
    });

    testWidgets('a seta continua recolhendo o cabeçalho', (tester) async {
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
        onTakePhoto: () {},
      );

      await tester.tap(find.byIcon(Icons.expand_less));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(WsPhotoGrid), findsNothing);
      expect(find.byIcon(Icons.expand_more), findsOneWidget);
    });
  });

  group('seleção múltipla', () {
    Future<void> startSelection(WidgetTester tester) async {
      await tester.tap(_id('select'));
      await tester.pump();
    }

    String countText(WidgetTester tester) => tester
        .widget<Text>(
          find.descendant(
            of: _id('selectionCount'),
            matching: find.byType(Text),
          ),
        )
        .data!;

    testWidgets('marca, conta, compartilha tudo de uma vez e sai', (
      tester,
    ) async {
      final sharer = _FakeSharer();
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
        sharer: sharer,
      );
      await startSelection(tester);

      expect(find.text('Toque nas fotos para marcar'), findsOneWidget);
      expect(_id('selectCancel'), findsOneWidget);
      expect(countText(tester), '0 selecionadas');

      await tester.tap(_id('photo.101'));
      await tester.tap(_id('photo.105'));
      await tester.tap(_id('photo.106'));
      await tester.pump();
      expect(countText(tester), '3 selecionadas');
      expect(find.text('Compartilhar (3)'), findsOneWidget);
      // Toque de novo desmarca; nada abriu o visualizador.
      await tester.tap(_id('photo.106'));
      await tester.pump();
      expect(countText(tester), '2 selecionadas');
      expect(_id('viewer.close'), findsNothing);

      await tester.tap(_id('selectionShare'));
      await tester.pumpAndSettle();

      expect(sharer.downloads.single, [
        'OS-1234-ENTRADA-1.webp',
        'OS-1234-DEFEITO-2.webp',
      ]);
      expect(sharer.shares, hasLength(1));
      expect(_id('selectionCount'), findsNothing);
      expect(_id('select'), findsOneWidget);
    });

    testWidgets('Cancelar sai sem compartilhar', (tester) async {
      final sharer = _FakeSharer();
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
        sharer: sharer,
      );
      await startSelection(tester);
      await tester.tap(_id('photo.101'));
      await tester.pump();

      await tester.tap(_id('selectCancel'));
      await tester.pump();

      expect(_id('selectionCount'), findsNothing);
      expect(sharer.downloads, isEmpty);
      // De volta ao normal: o toque abre o visualizador.
      await tester.tap(_id('photo.101'));
      await tester.pumpAndSettle();
      expect(_id('viewer.close'), findsOneWidget);
    });

    testWidgets('releitura mantém a seleção pelo id e tira as que saíram', (
      tester,
    ) async {
      final repo = _repoWith(samplePhotos());
      final controller = OrderPhotosController(
        orderId: 1234,
        repository: repo,
        clock: () => DateTime.utc(2026, 12, 8, 21),
      );
      addTearDown(controller.dispose);
      final sharer = _FakeSharer();
      await pumpAppWidget(
        tester,
        Provider<ServiceOrderPhotoRepository>.value(
          value: repo,
          child: Scaffold(
            body: SingleChildScrollView(
              child: OrderPhotosAccordion(
                info: _info(),
                initiallyExpanded: true,
                controller: controller,
                sharer: sharer,
                imageProvider: _memoryImage,
              ),
            ),
          ),
        ),
        surfaceSize: const Size(390, 844),
      );
      await tester.pumpAndSettle();
      await startSelection(tester);
      await tester.tap(_id('photo.101'));
      await tester.tap(_id('photo.104'));
      await tester.pump();

      // Releitura: sai a 104 e chega uma foto nova (107).
      repo.onList = (_, _) async => Ok(
        Modified(
          buildPhotoList(
            items: [
              ...samplePhotos().where((p) => p.id != 104),
              buildPhoto(id: 107, category: PhotoCategory.pronto),
            ],
          ),
          '"v2"',
        ),
      );
      await controller.load();
      await tester.pump();

      expect(countText(tester), '1 selecionada');
      await tester.tap(_id('selectionShare'));
      await tester.pumpAndSettle();
      expect(sharer.downloads.single, ['OS-1234-ENTRADA-1.webp']);
    });

    testWidgets('download falho mantém a seleção', (tester) async {
      final sharer = _FakeSharer()..fail = true;
      await _pump(
        tester,
        repo: _repoWith(samplePhotos()),
        initiallyExpanded: true,
        sharer: sharer,
      );
      await startSelection(tester);
      await tester.tap(_id('photo.102'));
      await tester.pump();
      await tester.tap(_id('selectionShare'));
      await tester.pumpAndSettle();

      expect(sharer.shares, isEmpty);
      expect(countText(tester), '1 selecionada');
      expect(find.text(photoShareErrorText), findsOneWidget);
      SnackBarUtil().hideCurrent();
      await tester.pumpAndSettle();
    });
  });
}
