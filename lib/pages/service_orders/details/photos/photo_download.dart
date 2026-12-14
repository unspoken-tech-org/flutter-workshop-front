import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Resultado de [PhotoDownloader.download].
sealed class PhotoDownloadResult {
  const PhotoDownloadResult();
}

/// Arquivo salvo em [path] (desktop).
final class PhotoSaved extends PhotoDownloadResult {
  const PhotoSaved({required this.path, required this.directory});

  final String path;
  final String directory;
}

/// O navegador recebeu a URL e cuida do download (Web).
final class PhotoOpenedInBrowser extends PhotoDownloadResult {
  const PhotoOpenedInBrowser();
}

final class PhotoDownloadFailed extends PhotoDownloadResult {
  const PhotoDownloadFailed();
}

/// Baixa a foto original. No desktop salva em Downloads sem sobrescrever;
/// na Web abre a URL assinada (a API manda `content-disposition`).
abstract interface class PhotoDownloader {
  Future<PhotoDownloadResult> download(
    ServiceOrderPhoto photo, {
    required String fallbackName,
  });

  /// Abre a pasta no gerenciador de arquivos.
  Future<bool> openFolder(String directory);
}

/// Implementação padrão: `HttpClient` + `getDownloadsDirectory()` no
/// desktop, `url_launcher` na Web.
class PlatformPhotoDownloader implements PhotoDownloader {
  const PlatformPhotoDownloader();

  static const _tag = 'PhotoDownload';

  @override
  Future<PhotoDownloadResult> download(
    ServiceOrderPhoto photo, {
    required String fallbackName,
  }) async {
    final uri = Uri.parse(photo.url);
    if (kIsWeb) {
      final opened = await launchUrl(uri, webOnlyWindowName: '_blank');
      return opened
          ? const PhotoOpenedInBrowser()
          : const PhotoDownloadFailed();
    }
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final directory = await getDownloadsDirectory();
      if (directory == null) return const PhotoDownloadFailed();
      final response = await (await client.getUrl(
        uri,
      )).close().timeout(const Duration(seconds: 60));
      if (response.statusCode != HttpStatus.ok) {
        AppLogger.warning(_tag, 'download.status ${response.statusCode}');
        await response.drain<void>();
        return const PhotoDownloadFailed();
      }
      final name =
          filenameFromContentDisposition(
            response.headers.value('content-disposition'),
          ) ??
          fallbackName;
      final file = await _createUnique(directory.path, name);
      final sink = file.openWrite();
      try {
        await response.pipe(sink);
      } catch (_) {
        await file.delete().catchError((_) => file);
        rethrow;
      }
      return PhotoSaved(path: file.path, directory: directory.path);
    } catch (e) {
      AppLogger.warning(_tag, 'download.failed ${e.runtimeType}');
      return const PhotoDownloadFailed();
    } finally {
      client.close(force: true);
    }
  }

  /// Cria o arquivo de forma exclusiva: se outro processo criou o mesmo
  /// nome nesse meio tempo, tenta o próximo sufixo.
  Future<File> _createUnique(String directory, String name) async {
    for (var attempt = 0; attempt < 50; attempt++) {
      final path = uniqueFilePath(
        directory,
        name,
        exists: (p) => File(p).existsSync(),
      );
      try {
        final file = File(path);
        await file.create(exclusive: true);
        return file;
      } on FileSystemException {
        continue;
      }
    }
    throw const FileSystemException('Sem nome livre para a foto.');
  }

  @override
  Future<bool> openFolder(String directory) =>
      launchUrl(Uri.directory(directory));
}

/// `filename` (ou `filename*` UTF-8) do cabeçalho, só com o nome do arquivo
/// (sem pastas nem caracteres proibidos no Windows); `null` sem nome.
String? filenameFromContentDisposition(String? header) {
  if (header == null) return null;
  String? name;
  final extended = RegExp(
    r"filename\*\s*=\s*([^']*)'[^']*'([^;]+)",
    caseSensitive: false,
  ).firstMatch(header);
  if (extended != null) {
    try {
      name = Uri.decodeComponent(extended.group(2)!.trim());
    } on ArgumentError {
      name = null;
    } on FormatException {
      // `%` inválido ou UTF-8 quebrado: cai no `filename=` ou no padrão.
      name = null;
    }
  }
  if (name == null) {
    final plain = RegExp(
      r'filename\s*=\s*("([^"]*)"|[^;]+)',
      caseSensitive: false,
    ).firstMatch(header);
    name = (plain?.group(2) ?? plain?.group(1))?.trim();
  }
  if (name == null) return null;
  final base = name.split(RegExp(r'[\\/]')).last;
  final safe = base.replaceAll(RegExp(r'[<>:"|?*\x00-\x1F]'), '_').trim();
  if (safe.isEmpty || safe == '.' || safe == '..') return null;
  return safe;
}

/// Nome padrão da API (`OS-{id}-{CAT}-{n}.{ext}`), para quando a resposta
/// não traz `content-disposition`. [position] começa em 1 na categoria.
String photoFallbackFilename({
  required int orderId,
  required ServiceOrderPhoto photo,
  required int position,
}) {
  final path = Uri.tryParse(photo.url)?.path ?? '';
  final dot = path.lastIndexOf('.');
  final ext = dot >= 0 ? path.substring(dot + 1).toLowerCase() : '';
  final safeExt = RegExp(r'^[a-z0-9]{2,5}$').hasMatch(ext) ? ext : 'webp';
  return 'OS-$orderId-${photo.category.dbName}-$position.$safeExt';
}

/// Caminho em [directory] que ainda não existe: `a.webp`, `a (2).webp`,
/// `a (3).webp`…
String uniqueFilePath(
  String directory,
  String name, {
  required bool Function(String path) exists,
}) {
  final separator =
      directory.endsWith(Platform.pathSeparator) || directory.endsWith('/')
      ? ''
      : Platform.pathSeparator;
  final dot = name.lastIndexOf('.');
  final stem = dot > 0 ? name.substring(0, dot) : name;
  final ext = dot > 0 ? name.substring(dot) : '';
  var candidate = '$directory$separator$name';
  for (var n = 2; exists(candidate); n++) {
    candidate = '$directory$separator$stem ($n)$ext';
  }
  return candidate;
}
