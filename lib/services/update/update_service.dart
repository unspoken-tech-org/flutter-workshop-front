import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/logging/app_logger.dart';
import 'android_update_platform.dart';

/// Which releases this build may update to, derived from its own tag.
enum UpdateChannel {
  /// `vX.Y.Z`, no tag or any other suffix: final releases only.
  stable,

  /// `vX.Y.Z-rc.N`: production RCs and final releases.
  rc,

  /// `vX.Y.Z-rc.N-qa`: QA RCs only, because any other build would replace the
  /// QA app with one that talks to the production API.
  rcQa;

  static final _finalTag = RegExp(r'^v\d+\.\d+\.\d+$');
  static final _rcTag = RegExp(r'^v\d+\.\d+\.\d+-rc\.\d+$');
  static final _rcQaTag = RegExp(r'^v\d+\.\d+\.\d+-rc\.\d+-qa$');

  static UpdateChannel fromTag(String tag) {
    if (_rcTag.hasMatch(tag)) return rc;
    if (_rcQaTag.hasMatch(tag)) return rcQa;
    return stable;
  }

  /// Whether a published (non-draft) release belongs to this channel.
  bool accepts(String tag, {required bool isPrerelease}) => switch (this) {
    stable => !isPrerelease,
    rc => (isPrerelease ? _rcTag : _finalTag).hasMatch(tag),
    rcQa => isPrerelease && _rcQaTag.hasMatch(tag),
  };
}

enum UpdateInstallStage { downloading, verifying, launching }

class UpdateInstallException implements Exception {
  final String message;

  const UpdateInstallException(this.message);

  @override
  String toString() => message;
}

/// The user did not let the app install other apps (Android). Trying again asks
/// once more, so this is the only failure the user can solve in the app.
class UpdatePermissionDeniedException extends UpdateInstallException {
  const UpdatePermissionDeniedException()
    : super('Permissão para instalar apps não concedida');
}

/// The install stopped because [UpdateInstallCancellation.cancel] was called or
/// a newer install replaced it. Not a failure to show to the user.
class UpdateInstallCancelledException implements Exception {
  const UpdateInstallCancelledException();
}

/// Lets the caller of [UpdateService.downloadAndInstall] stop it (Android).
class UpdateInstallCancellation {
  final CancelToken _token = CancelToken();

  bool get isCancelled => _token.isCancelled;

  void cancel() => _token.cancel();
}

class ReleaseNoteEntry {
  final String version;
  final String notes;
  final DateTime publishedAt;

  const ReleaseNoteEntry({
    required this.version,
    required this.notes,
    required this.publishedAt,
  });
}

class UpdateInfo {
  final String latestVersion;
  final String currentVersion;
  final String downloadUrl;
  final String? checksumUrl;

  /// Expected SHA-256 of the `.apk`, from the asset digest on GitHub. Only set
  /// on Android, where [downloadUrl] is the `.apk`.
  final String? apkSha256;
  final String releaseNotes;
  final DateTime publishedAt;
  final List<ReleaseNoteEntry> releaseHistory;
  final bool hasTruncatedHistory;

  UpdateInfo({
    required this.latestVersion,
    required this.currentVersion,
    required this.downloadUrl,
    this.checksumUrl,
    this.apkSha256,
    required this.releaseNotes,
    required this.publishedAt,
    this.releaseHistory = const [],
    this.hasTruncatedHistory = false,
  });

  bool get hasUpdate => compareVersions(latestVersion, currentVersion) > 0;

  bool get supportsSilentInstall =>
      checksumUrl != null && checksumUrl!.isNotEmpty;

  @visibleForTesting
  static int compareVersions(String v1, String v2) {
    final parsed1 = _parseVersion(v1);
    final parsed2 = _parseVersion(v2);

    for (int i = 0; i < 3; i++) {
      final cmp = parsed1.core[i].compareTo(parsed2.core[i]);
      if (cmp != 0) return cmp;
    }

    final preCmp = _comparePreRelease(parsed1.preRelease, parsed2.preRelease);
    if (preCmp != 0) return preCmp;

    // Only compare +build metadata when both versions explicitly specify it,
    // because GitHub release tags (vX.Y.Z) omit +build while local builds may
    // carry pubspec build numbers.
    if (parsed1.build != null && parsed2.build != null) {
      return _compareIdentifiers(parsed1.build!, parsed2.build!);
    }
    return 0;
  }

  /// Dots, plus the hyphen right after a numeric identifier: `rc.10-qa` is
  /// [rc, 10, qa], so the RC number compares as a number and not as text.
  static final _preReleaseSeparator = RegExp(r'\.|(?<=(?:^|\.)\d+)-');

  static ({List<int> core, List<String>? preRelease, List<String>? build})
  _parseVersion(String raw) {
    var normalized = raw.trim();
    if (normalized.startsWith('v') || normalized.startsWith('V')) {
      normalized = normalized.substring(1);
    }

    final plusIndex = normalized.indexOf('+');
    List<String>? build;
    if (plusIndex != -1) {
      final buildStr = normalized.substring(plusIndex + 1);
      if (buildStr.isNotEmpty) {
        build = buildStr.split('.');
      }
      normalized = normalized.substring(0, plusIndex);
    }

    final dashIndex = normalized.indexOf('-');
    List<String>? preRelease;
    if (dashIndex != -1) {
      final preStr = normalized.substring(dashIndex + 1);
      if (preStr.isNotEmpty) {
        preRelease = preStr.split(_preReleaseSeparator);
      }
      normalized = normalized.substring(0, dashIndex);
    }

    final rawParts = normalized.split('.');
    final core = List<int>.generate(
      3,
      (i) => i < rawParts.length ? (int.tryParse(rawParts[i]) ?? 0) : 0,
    );
    return (core: core, preRelease: preRelease, build: build);
  }

  static int _comparePreRelease(List<String>? pre1, List<String>? pre2) {
    if (pre1 == null && pre2 == null) return 0;
    // A normal version has higher precedence than a pre-release version.
    if (pre1 == null) return 1;
    if (pre2 == null) return -1;
    return _compareIdentifiers(pre1, pre2);
  }

  static int _compareIdentifiers(List<String> ids1, List<String> ids2) {
    final len = ids1.length < ids2.length ? ids1.length : ids2.length;
    for (int i = 0; i < len; i++) {
      final a = ids1[i];
      final b = ids2[i];
      final aNum = int.tryParse(a);
      final bNum = int.tryParse(b);
      if (aNum != null && bNum != null) {
        final cmp = aNum.compareTo(bNum);
        if (cmp != 0) return cmp;
      } else if (aNum != null) {
        // SemVer 2.0: numeric identifiers always have lower precedence.
        return -1;
      } else if (bNum != null) {
        return 1;
      } else {
        final cmp = a.compareTo(b);
        if (cmp != 0) return cmp;
      }
    }
    return ids1.length.compareTo(ids2.length);
  }
}

/// Why an update check could not finish.
enum UpdateCheckFailureReason {
  /// GitHub refused the request because the hourly quota is spent
  /// (`429`, or `403` with `x-ratelimit-remaining: 0`).
  rateLimited,

  /// The feed answered with an unexpected HTTP status.
  badStatus,

  /// The feed answered with a body that is not a release or a list.
  invalidPayload,

  /// No response: offline, DNS, timeout or TLS failure.
  network,

  /// Any other error while checking.
  unexpected,
}

/// Outcome of [UpdateService.checkForUpdates].
sealed class UpdateCheckResult {
  const UpdateCheckResult();
}

/// No release feed is configured, so the check did not run.
final class UpdateCheckDisabled extends UpdateCheckResult {
  const UpdateCheckDisabled();
}

/// The feed answered. [info] is `null` when it has no published release.
final class UpdateCheckCompleted extends UpdateCheckResult {
  final UpdateInfo? info;

  const UpdateCheckCompleted(this.info);
}

/// The check ran but failed; the failure is already in the log.
final class UpdateCheckFailed extends UpdateCheckResult {
  final UpdateCheckFailureReason reason;
  final int? statusCode;

  const UpdateCheckFailed(this.reason, {this.statusCode});
}

class _ParsedRelease {
  final String version;
  final String notes;
  final DateTime publishedAt;
  final String downloadUrl;
  final String? checksumUrl;
  final String? apkSha256;

  const _ParsedRelease({
    required this.version,
    required this.notes,
    required this.publishedAt,
    required this.downloadUrl,
    this.checksumUrl,
    this.apkSha256,
  });
}

class UpdateService {
  static const String _logTag = 'Update';
  static const int _maxPages = 3;
  static const String _emptyNotesFallback = 'Sem notas de atualização';

  final Dio _dio;
  final Future<void> Function(String exePath) _installerLauncher;
  final void Function() _onExit;
  final Directory? _tempDirectory;
  final bool _isWindows;
  final bool _isAndroid;
  final AndroidUpdatePlatform _androidPlatform;
  final Future<PackageInfo> Function() _packageInfoLoader;
  final String _feedUrl;
  final String _githubOwner;
  final String _githubRepo;
  final String _releaseTag;

  /// Canal deste build, definido pela tag gravada nele.
  final UpdateChannel channel;

  /// Se a checagem automática do boot já rodou nesta execução do app.
  bool hasCheckedOnStartup = false;

  /// The Android install in progress; a newer one cancels it.
  ({CancelToken token, Future<void> done})? _androidInstall;

  UpdateService({
    Dio? dio,
    Future<void> Function(String exePath)? installerLauncher,
    void Function()? onExit,
    Directory? tempDirectory,
    bool? isWindows,
    bool? isAndroid,
    AndroidUpdatePlatform androidPlatform =
        const ChannelAndroidUpdatePlatform(),
    Future<PackageInfo> Function()? packageInfoLoader,
    String feedUrl = '',
    String githubOwner = '',
    String githubRepo = '',
    String releaseTag = '',
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 10),
               headers: const {'Accept': 'application/vnd.github.v3+json'},
             ),
           ),
       _installerLauncher = installerLauncher ?? _defaultInstallerLauncher,
       _onExit = onExit ?? (() => exit(0)),
       _tempDirectory = tempDirectory,
       _isWindows = isWindows ?? (!kIsWeb && Platform.isWindows),
       _isAndroid = isAndroid ?? (!kIsWeb && Platform.isAndroid),
       _androidPlatform = androidPlatform,
       _packageInfoLoader = packageInfoLoader ?? PackageInfo.fromPlatform,
       _feedUrl = feedUrl,
       _githubOwner = githubOwner,
       _githubRepo = githubRepo,
       _releaseTag = releaseTag,
       channel = UpdateChannel.fromTag(releaseTag);

  /// Whether [downloadAndInstall] can install [info] on this platform.
  /// Otherwise the update is only offered through the browser.
  bool canInstall(UpdateInfo info) =>
      (_isWindows && info.supportsSilentInstall) ||
      (_isAndroid && info.apkSha256 != null);

  /// Whether an install in progress can be cancelled. On Windows it cannot: the
  /// app exits when the installer starts.
  bool get canCancelInstall => _isAndroid;

  static Future<void> _defaultInstallerLauncher(String exePath) async {
    await Process.start('cmd', [
      '/c',
      'start',
      '',
      exePath,
      '/SILENT',
      '/CLOSEAPPLICATIONS',
      '/RESTARTAPPLICATIONS',
    ], mode: ProcessStartMode.detached);
  }

  Future<UpdateCheckResult> checkForUpdates() async {
    final configuredFeedUrl = _feedUrl;
    final String releaseUrl;
    if (configuredFeedUrl.isNotEmpty) {
      releaseUrl = configuredFeedUrl;
    } else {
      final owner = _githubOwner;
      final repo = _githubRepo;

      if (owner.isEmpty || repo.isEmpty) {
        AppLogger.info(_logTag, 'Check skipped: no release feed configured');
        return const UpdateCheckDisabled();
      }
      releaseUrl =
          'https://api.github.com/repos/$owner/$repo/releases?per_page=50';
    }

    // PackageInfo só conhece X.Y.Z; num RC, o rc.N vem da tag do build.
    final currentVersion = channel == UpdateChannel.stable
        ? (await _packageInfoLoader()).version
        : _releaseTag.substring(1);
    AppLogger.info(
      _logTag,
      'Check started: channel=${channel.name} current=$currentVersion '
      'source=${configuredFeedUrl.isNotEmpty ? 'feed' : 'github'} '
      'host=${Uri.tryParse(releaseUrl)?.host}',
    );

    try {
      String? nextUrl = releaseUrl;
      var pagesFetched = 0;
      var hasTruncatedHistory = false;
      final parsedReleases = <_ParsedRelease>[];

      while (nextUrl != null && pagesFetched < _maxPages) {
        final response = await _dio.get<dynamic>(nextUrl);

        if (response.statusCode != 200) {
          final failure = _httpFailure(
            response.statusCode,
            response.headers,
            page: pagesFetched + 1,
          );
          if (pagesFetched == 0) return failure;
          break;
        }

        pagesFetched++;
        final rawData = response.data;
        final bool isListResponse;
        final List<dynamic> rawItems;

        if (rawData is Map<String, dynamic>) {
          isListResponse = false;
          rawItems = [rawData];
        } else if (rawData is List<dynamic>) {
          isListResponse = true;
          rawItems = rawData;
        } else {
          AppLogger.warning(
            _logTag,
            'Check got unexpected payload type=${rawData.runtimeType} '
            'page=$pagesFetched',
          );
          if (pagesFetched == 1) {
            return const UpdateCheckFailed(
              UpdateCheckFailureReason.invalidPayload,
            );
          }
          break;
        }

        final pageParsed = <_ParsedRelease>[];
        for (final item in rawItems) {
          if (item is! Map<String, dynamic>) continue;
          final parsed = _parseRelease(item);
          if (parsed != null) {
            pageParsed.add(parsed);
          }
        }
        parsedReleases.addAll(pageParsed);

        if (!isListResponse || rawItems.isEmpty) {
          break;
        }

        final nextLink = _extractNextPageUrl(response.headers);
        if (nextLink == null) {
          break;
        }

        final hasReachedCurrentOrOlder = pageParsed.any(
          (r) => UpdateInfo.compareVersions(r.version, currentVersion) <= 0,
        );
        if (hasReachedCurrentOrOlder) {
          break;
        }

        if (pagesFetched >= _maxPages) {
          hasTruncatedHistory = true;
          break;
        }

        nextUrl = nextLink;
      }

      if (parsedReleases.isEmpty) {
        AppLogger.info(_logTag, 'Check result: no published releases found');
        return const UpdateCheckCompleted(null);
      }

      parsedReleases.sort(
        (a, b) => UpdateInfo.compareVersions(b.version, a.version),
      );

      final latest = parsedReleases.first;
      final releaseHistory = parsedReleases
          .where(
            (r) => UpdateInfo.compareVersions(r.version, currentVersion) > 0,
          )
          .map(
            (r) => ReleaseNoteEntry(
              version: r.version,
              notes: r.notes,
              publishedAt: r.publishedAt,
            ),
          )
          .toList(growable: false);

      final info = UpdateInfo(
        latestVersion: latest.version,
        currentVersion: currentVersion,
        downloadUrl: latest.downloadUrl,
        checksumUrl: latest.checksumUrl,
        apkSha256: latest.apkSha256,
        releaseNotes: latest.notes,
        publishedAt: latest.publishedAt,
        releaseHistory: releaseHistory,
        hasTruncatedHistory: hasTruncatedHistory,
      );
      AppLogger.info(
        _logTag,
        'Check result: current=$currentVersion latest=${info.latestVersion} '
        'hasUpdate=${info.hasUpdate} '
        'silentInstall=${canInstall(info)} '
        'newerVersions=${releaseHistory.length} pages=$pagesFetched '
        'truncated=$hasTruncatedHistory',
      );
      return UpdateCheckCompleted(info);
    } on DioException catch (e, st) {
      final response = e.response;
      if (response != null) {
        return _httpFailure(response.statusCode, response.headers, page: null);
      }
      debugPrint('Erro ao verificar atualizações: ${e.type}');
      AppLogger.warning(
        _logTag,
        'Check failed: network type=${e.type.name}',
        error: e,
        stackTrace: st,
      );
      return const UpdateCheckFailed(UpdateCheckFailureReason.network);
    } catch (e, st) {
      debugPrint('Erro ao verificar atualizações: $e');
      AppLogger.warning(_logTag, 'Check failed', error: e, stackTrace: st);
      return const UpdateCheckFailed(UpdateCheckFailureReason.unexpected);
    }
  }

  /// Logs a non-200 answer from the feed and maps it to a failure,
  /// telling GitHub's rate limit apart from other statuses.
  static UpdateCheckFailed _httpFailure(
    int? statusCode,
    Headers headers, {
    required int? page,
  }) {
    final pageInfo = page == null ? '' : ' page=$page';
    final remaining = headers.value('x-ratelimit-remaining');
    final isRateLimited =
        statusCode == 429 || (statusCode == 403 && remaining == '0');
    if (isRateLimited) {
      final resetEpoch = int.tryParse(headers.value('x-ratelimit-reset') ?? '');
      final resetAt = resetEpoch == null
          ? 'unknown'
          : DateTime.fromMillisecondsSinceEpoch(
              resetEpoch * 1000,
              isUtc: true,
            ).toIso8601String();
      AppLogger.warning(
        _logTag,
        'Check failed: rate limited status=$statusCode '
        'remaining=${remaining ?? 'unknown'} resetAt=$resetAt$pageInfo',
      );
      return UpdateCheckFailed(
        UpdateCheckFailureReason.rateLimited,
        statusCode: statusCode,
      );
    }
    AppLogger.warning(_logTag, 'Check failed: status=$statusCode$pageInfo');
    return UpdateCheckFailed(
      UpdateCheckFailureReason.badStatus,
      statusCode: statusCode,
    );
  }

  _ParsedRelease? _parseRelease(Map<String, dynamic> data) {
    if (data['draft'] == true) return null;

    final rawTag = data['tag_name'];
    if (rawTag is! String || rawTag.trim().isEmpty) {
      return null;
    }
    final tag = rawTag.trim();
    if (!channel.accepts(tag, isPrerelease: data['prerelease'] == true)) {
      return null;
    }
    final version = tag.replaceFirst(RegExp(r'^[vV]'), '');
    if (version.isEmpty) return null;

    final publishedAtRaw =
        (data['published_at'] as String?) ?? (data['created_at'] as String?);
    if (publishedAtRaw == null) return null;
    final publishedAt = DateTime.tryParse(publishedAtRaw);
    if (publishedAt == null) return null;

    final rawNotes = (data['body'] as String?) ?? '';

    String? downloadUrl;
    String? checksumUrl;
    String? apkUrl;
    String? apkSha256;
    final assets = data['assets'] as List<dynamic>?;
    if (assets != null) {
      for (final asset in assets) {
        if (asset is! Map<String, dynamic>) continue;
        final name = (asset['name'] as String?)?.toLowerCase();
        final browserUrl = asset['browser_download_url'] as String?;
        if (name == null || browserUrl == null) continue;
        if (downloadUrl == null && name.endsWith('.exe')) {
          downloadUrl = browserUrl;
        } else if (checksumUrl == null && name.endsWith('.sha256')) {
          checksumUrl = browserUrl;
        } else if (apkUrl == null && name.endsWith('.apk')) {
          apkUrl = browserUrl;
          apkSha256 = _parseSha256Digest(asset['digest']);
        }
      }
    }
    if (_isAndroid) {
      // Without an .apk there is nothing to install here: the release does not
      // exist for Android, not even in the history.
      if (apkUrl == null) return null;
      return _ParsedRelease(
        version: version,
        notes: _cleanReleaseNotes(rawNotes),
        publishedAt: publishedAt,
        downloadUrl: apkUrl,
        apkSha256: apkSha256,
      );
    }
    downloadUrl ??= (data['html_url'] as String?) ?? '';

    return _ParsedRelease(
      version: version,
      notes: _cleanReleaseNotes(rawNotes),
      publishedAt: publishedAt,
      downloadUrl: downloadUrl,
      checksumUrl: checksumUrl,
    );
  }

  static String? _extractNextPageUrl(Headers headers) {
    final linkValues = headers['link'];
    if (linkValues == null || linkValues.isEmpty) return null;
    final combined = linkValues.join(',');
    final match = RegExp(
      r'<([^>]+)>[^,]*;\s*rel="next"',
      caseSensitive: false,
    ).firstMatch(combined);
    return match?.group(1);
  }

  /// Downloads, verifies and launches the installer. On Windows the app exits
  /// afterwards; on Android it stays open behind the system installer.
  ///
  /// [cancellation] only has effect on Android.
  Future<void> downloadAndInstall(
    UpdateInfo updateInfo, {
    void Function(double? progress)? onProgress,
    void Function(UpdateInstallStage stage)? onStageChange,
    UpdateInstallCancellation? cancellation,
  }) async {
    AppLogger.info(
      _logTag,
      'Install started: ${updateInfo.currentVersion} -> '
      '${updateInfo.latestVersion}',
    );
    if (_isAndroid) {
      return _installOnAndroid(
        updateInfo,
        token: (cancellation ?? UpdateInstallCancellation())._token,
        onProgress: onProgress,
        onStageChange: onStageChange,
      );
    }
    if (!_isWindows) {
      AppLogger.warning(_logTag, 'Install aborted: not running on Windows');
      throw const UpdateInstallException(
        'Atualização automática disponível apenas no Windows.',
      );
    }
    final checksumUrl = updateInfo.checksumUrl;
    if (checksumUrl == null || checksumUrl.isEmpty) {
      AppLogger.warning(_logTag, 'Install aborted: release has no .sha256');
      throw const UpdateInstallException(
        'Arquivo de verificação SHA-256 não encontrado nesta versão.',
      );
    }

    onStageChange?.call(UpdateInstallStage.downloading);
    final Response<String> checksumResponse;
    try {
      checksumResponse = await _dio.get<String>(
        checksumUrl,
        options: Options(responseType: ResponseType.plain),
      );
    } catch (e, st) {
      AppLogger.error(
        _logTag,
        'Checksum download failed',
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
    final expectedHash = _parseSha256(checksumResponse.data);
    if (expectedHash == null) {
      AppLogger.error(_logTag, 'Checksum file has invalid format');
      throw const UpdateInstallException(
        'Formato inválido no arquivo de verificação SHA-256.',
      );
    }

    final dir = _tempDirectory ?? Directory.systemTemp;
    final savePath =
        '${dir.path}${Platform.pathSeparator}workshop_update_${DateTime.now().millisecondsSinceEpoch}.exe';
    final installerFile = File(savePath);
    AppLogger.info(_logTag, 'Checksum fetched; installer download started');
    final stopwatch = Stopwatch()..start();

    try {
      await _dio.download(
        updateInfo.downloadUrl,
        savePath,
        options: Options(receiveTimeout: const Duration(minutes: 5)),
        onReceiveProgress: _progressReporter(onProgress),
      );

      AppLogger.info(
        _logTag,
        'Download completed in ${stopwatch.elapsedMilliseconds}ms',
      );

      onStageChange?.call(UpdateInstallStage.verifying);
      if (await _sha256Of(installerFile) != expectedHash) {
        AppLogger.error(_logTag, 'SHA-256 verification failed');
        throw const UpdateInstallException(
          'Falha na verificação de integridade (SHA-256) do instalador.',
        );
      }

      AppLogger.info(_logTag, 'SHA-256 verification ok');

      onStageChange?.call(UpdateInstallStage.launching);
      AppLogger.info(_logTag, 'Launching installer');
      await _installerLauncher(savePath);
      AppLogger.info(_logTag, 'Installer launched; exiting app');
      await AppLogger.flush().timeout(
        const Duration(seconds: 2),
        onTimeout: () {},
      );
      _onExit();
    } catch (e, st) {
      AppLogger.error(_logTag, 'Install failed', error: e, stackTrace: st);
      if (await installerFile.exists()) {
        try {
          await installerFile.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// Permission, download, verification and system installer, in this order.
  ///
  /// The permission comes first because some Android versions kill the app when
  /// the user grants it. A newer call cancels the one in progress, and the
  /// installer never opens after a cancellation.
  Future<void> _installOnAndroid(
    UpdateInfo updateInfo, {
    required CancelToken token,
    void Function(double? progress)? onProgress,
    void Function(UpdateInstallStage stage)? onStageChange,
  }) async {
    final expectedHash = updateInfo.apkSha256;
    if (expectedHash == null) {
      AppLogger.warning(_logTag, 'Install aborted: .apk has no valid digest');
      throw const UpdateInstallException(
        'Esta versão não tem o código de verificação do arquivo',
      );
    }

    final previous = _androidInstall;
    final done = Completer<void>();
    _androidInstall = (token: token, done: done.future);
    File? apk;
    try {
      if (previous != null) {
        previous.token.cancel();
        await previous.done;
      }

      final granted = await _androidStep(
        token,
        failureMessage: 'Não foi possível pedir a permissão para instalar',
        step: _androidPlatform.ensureInstallPermission,
      );
      if (!granted) {
        AppLogger.warning(_logTag, 'Install aborted: permission denied');
        throw const UpdatePermissionDeniedException();
      }

      onStageChange?.call(UpdateInstallStage.downloading);
      await _keepScreenOn(true);
      final file = await _androidStep(
        token,
        failureMessage: 'Falha ao baixar a atualização',
        step: () async {
          final directory = await _androidPlatform.updateDirectory();
          // APKs of earlier attempts: by now no installer is reading them.
          if (await directory.exists()) await directory.delete(recursive: true);
          await directory.create(recursive: true);
          return File(
            '${directory.path}${Platform.pathSeparator}'
            'workshop_update_${DateTime.now().microsecondsSinceEpoch}.apk',
          );
        },
      );
      apk = file;
      await _androidStep(
        token,
        failureMessage: 'Falha ao baixar a atualização',
        step: () => _dio.download(
          updateInfo.downloadUrl,
          file.path,
          cancelToken: token,
          options: Options(receiveTimeout: const Duration(minutes: 5)),
          onReceiveProgress: _progressReporter(onProgress),
        ),
      );
      AppLogger.info(_logTag, 'Download completed');

      onStageChange?.call(UpdateInstallStage.verifying);
      final actualHash = await _androidStep(
        token,
        failureMessage: 'Falha ao verificar o arquivo baixado',
        step: () => _sha256Of(file),
      );
      if (actualHash != expectedHash) {
        AppLogger.error(_logTag, 'SHA-256 verification failed');
        throw const UpdateInstallException(
          'O arquivo baixado falhou na verificação de integridade',
        );
      }
      AppLogger.info(_logTag, 'SHA-256 verification ok');

      onStageChange?.call(UpdateInstallStage.launching);
      const launchFailure = 'Não foi possível abrir o instalador do Android';
      await _androidStep(
        token,
        failureMessage: launchFailure,
        step: _androidPlatform.waitUntilForeground,
      );
      try {
        await _androidPlatform.openInstaller(file.path);
      } catch (e, st) {
        AppLogger.error(
          _logTag,
          'Installer launch failed',
          error: e,
          stackTrace: st,
        );
        throw const UpdateInstallException(launchFailure);
      }
      AppLogger.info(_logTag, 'Installer launched');
    } catch (e) {
      if (apk != null) await _deleteQuietly(apk);
      rethrow;
    } finally {
      // Before `done`, so it never undoes the request of a newer install.
      await _keepScreenOn(false);
      if (_androidInstall?.token == token) _androidInstall = null;
      done.complete();
    }
  }

  /// Best effort: the install goes on even if the screen may turn off.
  Future<void> _keepScreenOn(bool enabled) async {
    try {
      await _androidPlatform.keepScreenOn(enabled);
    } catch (e, st) {
      AppLogger.warning(
        _logTag,
        'Keep screen on ($enabled) failed',
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Runs [step], giving up at once when [token] is cancelled and turning any
  /// other error into an [UpdateInstallException] with [failureMessage].
  static Future<T> _androidStep<T>(
    CancelToken token, {
    required String failureMessage,
    required Future<T> Function() step,
  }) async {
    void throwIfCancelled() {
      if (!token.isCancelled) return;
      AppLogger.info(_logTag, 'Install cancelled');
      throw const UpdateInstallCancelledException();
    }

    throwIfCancelled();
    final T result;
    try {
      result = await Future.any([
        step(),
        token.whenCancel.then((error) => throw error),
      ]);
    } catch (e, st) {
      throwIfCancelled();
      AppLogger.error(_logTag, 'Install failed', error: e, stackTrace: st);
      throw UpdateInstallException(failureMessage);
    }
    throwIfCancelled();
    return result;
  }

  /// The file may already be gone: dio removes it when a download fails.
  static Future<void> _deleteQuietly(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // Nothing to remove; leftovers are cleaned before the next download.
    }
  }

  static ProgressCallback _progressReporter(
    void Function(double? progress)? onProgress,
  ) {
    var lastLoggedBucket = -1;
    var loggedUnknownSize = false;
    return (received, total) {
      if (total <= 0) {
        if (!loggedUnknownSize) {
          loggedUnknownSize = true;
          AppLogger.info(_logTag, 'Download progress: size unknown');
        }
        onProgress?.call(null);
      } else {
        final fraction = (received / total).clamp(0.0, 1.0);
        final bucket = (fraction * 4).floor();
        if (bucket > lastLoggedBucket) {
          lastLoggedBucket = bucket;
          AppLogger.info(
            _logTag,
            'Download progress: ${bucket * 25}% ($received/$total bytes)',
          );
        }
        onProgress?.call(fraction);
      }
    };
  }

  static Future<String> _sha256Of(File file) async =>
      (await sha256.bind(file.openRead()).first).toString().toLowerCase();

  /// The asset `digest` of the GitHub API: `sha256:<64 hex>`.
  static String? _parseSha256Digest(Object? digest) {
    if (digest is! String) return null;
    final match = RegExp(r'^sha256:([a-fA-F0-9]{64})$').firstMatch(digest);
    return match?.group(1)?.toLowerCase();
  }

  static String? _parseSha256(String? content) {
    if (content == null) return null;
    final match = RegExp(r'\b([a-fA-F0-9]{64})\b').firstMatch(content);
    return match?.group(1)?.toLowerCase();
  }

  Future<void> openDownloadUrl(String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      throw Exception('Não foi possível abrir o link de download');
    }
  }

  String _cleanReleaseNotes(String rawNotes) {
    var result = rawNotes.replaceAll('\r\n', '\n').trimLeft();

    // Remove cabeçalho redundante de versão gerado pelo workflow de release
    // (ex: "## v1.6.0\n\n").
    result = result
        .replaceFirst(
          RegExp(r'^#{1,6}\s+v?\d+\.\d+\.\d+[^\n]*\n*', caseSensitive: false),
          '',
        )
        .trimLeft();

    // Remove cabeçalho redundante "Novidades" (ex: "### Novidades\n\n").
    result = result
        .replaceFirst(
          RegExp(r'^#{1,6}\s+novidades\s*(?:\n+|$)', caseSensitive: false),
          '',
        )
        .trimLeft();

    final cleaned = _stripMarkdown(result);
    return cleaned.isEmpty ? _emptyNotesFallback : cleaned;
  }

  String _stripMarkdown(String markdown) {
    var result = markdown;

    // Remove headers (# ## ###)
    result = result.replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '');

    // Remove bold (**texto** ou __texto__)
    result = result.replaceAllMapped(
      RegExp(r'\*\*(.+?)\*\*'),
      (m) => m.group(1)!,
    );
    // Only at word boundaries, so identifiers like `__init__` stay intact.
    result = result.replaceAllMapped(
      RegExp(
        r'(?<![\p{L}\p{N}_])__(?!\s)(.+?)(?<!\s)__(?![\p{L}\p{N}_])',
        unicode: true,
      ),
      (m) => m.group(1)!,
    );

    // Remove italic (*texto* ou _texto_)
    result = result.replaceAllMapped(RegExp(r'\*(.+?)\*'), (m) => m.group(1)!);
    // Only at word boundaries, so names like `device_customer_id` stay intact.
    result = result.replaceAllMapped(
      RegExp(
        r'(?<![\p{L}\p{N}_])_(?![\s_])(.+?)(?<![\s_])_(?![\p{L}\p{N}_])',
        unicode: true,
      ),
      (m) => m.group(1)!,
    );

    // Remove horizontal rules
    result = result.replaceAll(
      RegExp(r'^[\-\*_]{3,}\s*$', multiLine: true),
      '',
    );

    // Remove links [texto](url) -> texto
    result = result.replaceAllMapped(
      RegExp(r'\[([^\]]+)\]\([^\)]+\)'),
      (m) => m.group(1)!,
    );

    // Remove inline code `código`
    result = result.replaceAllMapped(RegExp(r'`([^`]+)`'), (m) => m.group(1)!);

    // Remove code blocks
    result = result.replaceAll(RegExp(r'```[\s\S]*?```'), '');

    // Remove múltiplas linhas em branco
    result = result.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    return result.trim();
  }
}
