import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/result/app_failure.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/core/state/safe_change_notifier_mixin.dart';
import 'package:flutter_workshop_front/core/ui/command.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/photo_download.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Uma foto a compartilhar e o nome do arquivo (`OS-{id}-{CAT}-{n}.{ext}`).
typedef PhotoShareItem = ({ServiceOrderPhoto photo, String filename});

/// Compartilhamento das fotos pelo menu do sistema (onde se escolhe o
/// WhatsApp): baixa para arquivos temporários e chama o `share_plus`.
abstract interface class PhotoSharer {
  /// Baixa cada foto para um arquivo temporário com o nome pedido; `null`
  /// se alguma falhar (os arquivos já baixados são apagados).
  Future<List<String>?> download(List<PhotoShareItem> items);

  /// Abre o menu de compartilhamento com todos os [paths] de uma vez.
  Future<void> share(List<String> paths);
}

/// [PhotoSharer] padrão: `HttpClient` + pasta temporária + `share_plus`.
///
/// A pasta `photo_share` do cache é apagada inteira no começo de cada
/// compartilhamento (o app de destino pode ainda estar lendo os arquivos
/// logo depois do menu fechar, então não se apaga no fim).
class PlatformPhotoSharer implements PhotoSharer {
  PlatformPhotoSharer({Future<Directory> Function()? cacheDir})
    : _cacheDir = cacheDir ?? getTemporaryDirectory;

  static const _tag = 'PhotoShare';
  static const _timeout = Duration(seconds: 60);
  final Future<Directory> Function() _cacheDir;

  /// Pasta dos arquivos temporários (`<cache>/photo_share`).
  Future<Directory> shareDirectory() async {
    final tmp = await _cacheDir();
    return Directory('${tmp.path}${Platform.pathSeparator}photo_share');
  }

  /// Apaga a pasta [shareDirectory] inteira (sobras de antes inclusive).
  Future<void> clean() async {
    try {
      final dir = await shareDirectory();
      if (await dir.exists()) await dir.delete(recursive: true);
    } on FileSystemException {
      // Limpeza oportunista: o SO também limpa o cache.
    }
  }

  @override
  Future<List<String>?> download(List<PhotoShareItem> items) async {
    await clean();
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final dir = await (await shareDirectory()).create(recursive: true);
      final paths = <String>[];
      for (final item in items) {
        final response = await (await client.getUrl(
          Uri.parse(item.photo.url),
        )).close().timeout(_timeout);
        if (response.statusCode != HttpStatus.ok) {
          AppLogger.warning(_tag, 'download.status ${response.statusCode}');
          await response.drain<void>();
          await clean();
          return null;
        }
        final path = uniqueFilePath(
          dir.path,
          item.filename,
          exists: (p) => File(p).existsSync(),
        );
        await response.pipe(File(path).openWrite()).timeout(_timeout);
        paths.add(path);
      }
      return paths;
    } catch (e) {
      AppLogger.warning(_tag, 'download.failed ${e.runtimeType}');
      await clean();
      return null;
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<void> share(List<String> paths) async {
    await SharePlus.instance.share(
      ShareParams(files: [for (final p in paths) XFile(p)]),
    );
  }
}

/// Nome do arquivo de [photo] como a API manda: posição (a partir de 1)
/// dentro da categoria, na ordem de [photos].
String photoShareFilename({
  required int orderId,
  required List<ServiceOrderPhoto> photos,
  required ServiceOrderPhoto photo,
}) {
  final position =
      photos
          .where((p) => p.category == photo.category)
          .toList()
          .indexWhere((p) => p.id == photo.id) +
      1;
  return photoFallbackFilename(
    orderId: orderId,
    photo: photo,
    position: position < 1 ? 1 : position,
  );
}

/// Estado do compartilhamento no celular: [shareCommand] cobre o download e
/// o menu; um segundo toque com ele rodando é ignorado.
class PhotoShareController extends ChangeNotifier with SafeChangeNotifierMixin {
  PhotoShareController({required PhotoSharer sharer}) : _sharer = sharer {
    shareCommand = Command<List<PhotoShareItem>, void>(_share)
      ..addListener(notifyListeners);
  }

  final PhotoSharer _sharer;
  late final Command<List<PhotoShareItem>, void> shareCommand;

  bool get isSharing => shareCommand.running;

  /// `true` se o menu abriu (ou a tela saiu durante o download e nada foi
  /// aberto); `false` se o download ou o menu falhou; `null` se já havia um
  /// compartilhamento em andamento.
  Future<bool?> share(List<PhotoShareItem> items) async {
    final result = await shareCommand.execute(items);
    return switch (result) {
      null => null,
      Ok() => true,
      Err() => false,
    };
  }

  Future<Result<void>> _share(List<PhotoShareItem> items) async {
    final paths = await _sharer.download(items);
    if (paths == null) {
      return const Err(NetworkFailure());
    }
    // A tela fechou durante o download: não abre o menu.
    if (isDisposed) return const Ok(null);
    try {
      await _sharer.share(paths);
    } catch (e) {
      AppLogger.warning('PhotoShare', 'share.failed ${e.runtimeType}');
      return Err(UnexpectedFailure(cause: e));
    }
    return const Ok(null);
  }

  @override
  void dispose() {
    shareCommand.dispose();
    super.dispose();
  }
}

/// Aviso de falha no download ou no menu de compartilhar.
const photoShareErrorText =
    'Não foi possível compartilhar a foto. Tente de novo.';
