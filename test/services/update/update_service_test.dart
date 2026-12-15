import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/logging/log_sink.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';
import 'package:flutter_workshop_front/widgets/shared/update_dialog.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../support/fakes/fake_android_update_platform.dart';
import '../../support/http/stub_http_client_adapter.dart';

class _FeedAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final payload = jsonEncode({
      'tag_name': 'v1.6.0',
      'body': '## Novidades\n\n- Auto-update',
      'published_at': '2026-11-22T12:00:00Z',
      'html_url': 'https://example.com/release',
      'assets': [
        {
          'name': 'Workshop.App-Setup-1.6.0.exe',
          'browser_download_url': 'http://192.168.122.1:8787/setup.exe',
        },
        {
          'name': 'Workshop.App-Setup-1.6.0.exe.sha256',
          'browser_download_url': 'http://192.168.122.1:8787/setup.exe.sha256',
        },
      ],
    });
    return ResponseBody.fromString(
      payload,
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _DynamicFeedAdapter implements HttpClientAdapter {
  final Map<String, ({Object body, Map<String, List<String>> headers})>
  responses;
  final List<String> requestedUrls = [];

  _DynamicFeedAdapter(this.responses);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final url = options.uri.toString();
    requestedUrls.add(url);
    final entry = responses[url];
    if (entry == null) {
      return ResponseBody.fromString('Not Found', 404);
    }
    return ResponseBody.fromString(
      jsonEncode(entry.body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        ...entry.headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _releaseJson({
  String? tagName,
  String? body,
  String publishedAt = '2026-11-22T12:00:00Z',
  bool draft = false,
  bool prerelease = false,
  String? exeUrl,
  String? shaUrl,
  String htmlUrl = 'https://example.com/release',
}) {
  final assets = <Map<String, dynamic>>[];
  if (exeUrl != null) {
    assets.add({'name': 'Workshop-Setup.exe', 'browser_download_url': exeUrl});
  }
  if (shaUrl != null) {
    assets.add({
      'name': 'Workshop-Setup.exe.sha256',
      'browser_download_url': shaUrl,
    });
  }
  return {
    if (tagName != null) 'tag_name': tagName,
    'body': body,
    'published_at': publishedAt,
    'draft': draft,
    'prerelease': prerelease,
    'html_url': htmlUrl,
    'assets': assets,
  };
}

class _FakeUpdateAdapter implements HttpClientAdapter {
  final Uint8List exeBytes;
  final String sha256Body;

  _FakeUpdateAdapter({required this.exeBytes, required this.sha256Body});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.uri.path.endsWith('.sha256')) {
      final bytes = utf8.encode(sha256Body);
      return ResponseBody.fromBytes(
        bytes,
        200,
        headers: {
          Headers.contentTypeHeader: ['text/plain'],
        },
      );
    }
    return ResponseBody.fromBytes(
      exeBytes,
      200,
      headers: {
        Headers.contentTypeHeader: ['application/octet-stream'],
        Headers.contentLengthHeader: ['${exeBytes.length}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

UpdateInfo? _infoOf(UpdateCheckResult result) {
  expect(result, isA<UpdateCheckCompleted>());
  return (result as UpdateCheckCompleted).info;
}

class _StatusAdapter implements HttpClientAdapter {
  final int statusCode;
  final Map<String, List<String>> headers;

  _StatusAdapter(this.statusCode, {this.headers = const {}});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    '{"message":"error"}',
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
      ...headers,
    },
  );

  @override
  void close({bool force = false}) {}
}

class _OfflineAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => throw DioException.connectionError(
    requestOptions: options,
    reason: 'offline',
  );

  @override
  void close({bool force = false}) {}
}

class _MemorySink implements LogSink {
  final List<String> lines = [];

  @override
  String? get directoryPath => null;

  @override
  void write(String line) => lines.add(line);

  @override
  Future<void> flush() async {}
}

UpdateInfo _makeInfo({
  required String latest,
  required String current,
  String? checksumUrl,
}) {
  return UpdateInfo(
    latestVersion: latest,
    currentVersion: current,
    downloadUrl: 'https://example.com/setup.exe',
    checksumUrl: checksumUrl,
    releaseNotes: 'notes',
    publishedAt: DateTime(2026, 11, 22),
  );
}

void main() {
  group('UpdateInfo version comparison', () {
    test('stable release is newer than pre-release of same version', () {
      expect(
        _makeInfo(latest: '1.2.0', current: '1.2.0-test').hasUpdate,
        isTrue,
      );
      expect(
        _makeInfo(latest: '1.2.0', current: '1.2.0-rc.1').hasUpdate,
        isTrue,
      );
      expect(
        _makeInfo(latest: '1.2.0-test', current: '1.2.0').hasUpdate,
        isFalse,
      );
    });

    test('compares pre-release identifiers with SemVer precedence', () {
      expect(
        _makeInfo(latest: '1.2.0-rc.2', current: '1.2.0-rc.1').hasUpdate,
        isTrue,
      );
      expect(
        _makeInfo(latest: '1.2.0-rc.10', current: '1.2.0-rc.2').hasUpdate,
        isTrue,
      );
      expect(
        _makeInfo(latest: '1.2.0-beta', current: '1.2.0-alpha').hasUpdate,
        isTrue,
      );
    });

    test('compares the RC number as a number when the tag ends in -qa', () {
      const ascending = [
        '2.7.0-rc.2-qa',
        '2.7.0-rc.10-qa',
        '2.7.0-rc.11',
        '2.7.0',
      ];
      for (var i = 1; i < ascending.length; i++) {
        final (older, newer) = (ascending[i - 1], ascending[i]);
        expect(
          _makeInfo(latest: newer, current: older).hasUpdate,
          isTrue,
          reason: '$older -> $newer',
        );
        expect(
          _makeInfo(latest: older, current: newer).hasUpdate,
          isFalse,
          reason: '$newer -> $older',
        );
      }
    });

    test('compares build metadata only when both versions include it', () {
      expect(
        _makeInfo(latest: '1.2.0+2', current: '1.2.0+1').hasUpdate,
        isTrue,
      );
      expect(
        _makeInfo(latest: '1.2.0+1', current: '1.2.0+2').hasUpdate,
        isFalse,
      );
      expect(_makeInfo(latest: '1.5.2', current: '1.5.2+1').hasUpdate, isFalse);
    });

    test('handles v prefix and standard major/minor/patch bumps', () {
      expect(_makeInfo(latest: 'v1.5.3', current: '1.5.2').hasUpdate, isTrue);
      expect(_makeInfo(latest: '1.5.2', current: '1.5.2').hasUpdate, isFalse);
      expect(_makeInfo(latest: '1.5.1', current: '1.5.2').hasUpdate, isFalse);
    });
  });

  group('UpdateService.checkForUpdates', () {
    test(
      'uses custom feedUrlOverride and parses exe and sha256 assets',
      () async {
        final dio = Dio()..httpClientAdapter = _FeedAdapter();
        final service = UpdateService(
          dio: dio,
          feedUrl: 'http://192.168.122.1:8787/latest.json',
          packageInfoLoader: () async => PackageInfo(
            appName: 'Workshop App',
            packageName: 'workshop',
            version: '1.5.9',
            buildNumber: '1',
          ),
        );

        final info = _infoOf(await service.checkForUpdates());

        expect(info, isNotNull);
        expect(info!.latestVersion, '1.6.0');
        expect(info.currentVersion, '1.5.9');
        expect(info.hasUpdate, isTrue);
        expect(info.downloadUrl, 'http://192.168.122.1:8787/setup.exe');
        expect(info.checksumUrl, 'http://192.168.122.1:8787/setup.exe.sha256');
        expect(info.releaseNotes, '- Auto-update');
        expect(info.releaseHistory, hasLength(1));
        expect(info.releaseHistory.first.version, '1.6.0');
        expect(info.releaseHistory.first.notes, '- Auto-update');
        expect(info.hasTruncatedHistory, isFalse);
      },
    );

    // Os apps Windows já instalados (v2.4.0) usam o primeiro .exe e o primeiro
    // .sha256 da release; o .apk não pode mudar essa escolha.
    group('with a release that also has the Android .apk', () {
      const exe = 'Eletroluk.WorkShop-Setup-2.5.0.exe';
      const sha = '$exe.sha256';
      const apk = 'Eletroluk.WorkShop-2.5.0.apk';
      const orders = [
        [exe, sha, apk],
        [exe, apk, sha],
        [sha, exe, apk],
        [sha, apk, exe],
        [apk, exe, sha],
        [apk, sha, exe],
      ];

      for (final order in orders) {
        test('picks the .exe and its checksum from $order', () async {
          final adapter = StubHttpClientAdapter.json(
            data: {
              ..._releaseJson(tagName: 'v2.5.0', body: '- Android'),
              'assets': [
                for (final name in order)
                  {
                    'name': name,
                    'browser_download_url': 'https://example.com/$name',
                  },
              ],
            },
          );
          final service = UpdateService(
            dio: testDio(adapter),
            feedUrl: 'https://example.com/latest.json',
            isWindows: true,
            isAndroid: false,
            packageInfoLoader: () async => PackageInfo(
              appName: 'Workshop App',
              packageName: 'workshop',
              version: '2.4.0',
              buildNumber: '1',
            ),
          );

          final info = _infoOf(await service.checkForUpdates());

          expect(info?.hasUpdate, isTrue);
          expect(info?.downloadUrl, 'https://example.com/$exe');
          expect(info?.checksumUrl, 'https://example.com/$sha');
        });
      }
    });

    test(
      'parses multiple releases, filters drafts/prereleases/old, and sorts by SemVer',
      () async {
        const url =
            'https://api.github.com/repos/org/repo/releases?per_page=50';
        final adapter = _DynamicFeedAdapter({
          url: (
            body: [
              _releaseJson(
                tagName: 'v1.4.0',
                body: '## v1.4.0\n\n### Novidades\n\n- Recurso 1.4',
                publishedAt: '2026-11-20T10:00:00Z',
                exeUrl: 'https://example.com/1.4.0.exe',
              ),
              _releaseJson(
                tagName: 'v1.6.0-rc.1',
                body: 'Prerelease',
                prerelease: true,
              ),
              _releaseJson(
                tagName: 'v1.7.0',
                body: 'Draft release',
                draft: true,
              ),
              _releaseJson(body: 'Missing tag_name'),
              _releaseJson(
                tagName: 'v1.5.0',
                body: '## v1.5.0\n\n### Novidades\n\n- Recurso 1.5',
                publishedAt: '2026-11-22T12:00:00Z',
                exeUrl: 'https://example.com/1.5.0.exe',
                shaUrl: 'https://example.com/1.5.0.exe.sha256',
              ),
              _releaseJson(
                tagName: 'v1.3.0',
                body: 'Current version',
                publishedAt: '2026-11-18T10:00:00Z',
              ),
              _releaseJson(
                tagName: 'v1.2.0',
                body: 'Older version',
                publishedAt: '2026-11-15T10:00:00Z',
              ),
            ],
            headers: const {},
          ),
        });

        final dio = Dio()..httpClientAdapter = adapter;
        final service = UpdateService(
          dio: dio,
          feedUrl: url,
          packageInfoLoader: () async => PackageInfo(
            appName: 'Workshop App',
            packageName: 'workshop',
            version: '1.3.0',
            buildNumber: '1',
          ),
        );

        final info = _infoOf(await service.checkForUpdates());

        expect(info, isNotNull);
        expect(info!.latestVersion, '1.5.0');
        expect(info.hasUpdate, isTrue);
        expect(info.downloadUrl, 'https://example.com/1.5.0.exe');
        expect(info.checksumUrl, 'https://example.com/1.5.0.exe.sha256');
        expect(info.hasTruncatedHistory, isFalse);
        expect(info.releaseHistory.map((e) => e.version).toList(), [
          '1.5.0',
          '1.4.0',
        ]);
        expect(info.releaseHistory[0].notes, '- Recurso 1.5');
        expect(info.releaseHistory[1].notes, '- Recurso 1.4');
      },
    );

    test(
      'returns up-to-date UpdateInfo with empty releaseHistory when current >= latest',
      () async {
        const url =
            'https://api.github.com/repos/org/repo/releases?per_page=50';
        final adapter = _DynamicFeedAdapter({
          url: (
            body: [
              _releaseJson(
                tagName: 'v1.5.0',
                body: '## v1.5.0\n\n### Novidades\n\n- Atual',
                publishedAt: '2026-11-22T12:00:00Z',
                exeUrl: 'https://example.com/1.5.0.exe',
              ),
              _releaseJson(
                tagName: 'v1.4.0',
                body: 'Antiga',
                publishedAt: '2026-11-20T12:00:00Z',
              ),
            ],
            headers: const {},
          ),
        });

        final dio = Dio()..httpClientAdapter = adapter;
        final service = UpdateService(
          dio: dio,
          feedUrl: url,
          packageInfoLoader: () async => PackageInfo(
            appName: 'Workshop App',
            packageName: 'workshop',
            version: '1.5.0',
            buildNumber: '1',
          ),
        );

        final info = _infoOf(await service.checkForUpdates());

        expect(info, isNotNull);
        expect(info!.hasUpdate, isFalse);
        expect(info.latestVersion, '1.5.0');
        expect(info.releaseHistory, isEmpty);
        expect(info.hasTruncatedHistory, isFalse);
      },
    );

    test(
      'strips redundant version and Novidades headings and falls back when empty',
      () async {
        const url =
            'https://api.github.com/repos/org/repo/releases?per_page=50';
        final adapter = _DynamicFeedAdapter({
          url: (
            body: [
              _releaseJson(
                tagName: 'v2.2.0',
                body:
                    '## v2.2.0\r\n\r\n### Novidades\r\n\r\n- **Novo** relatório\r\n\r\n### Correções\r\n\r\n- Ajuste no filtro',
              ),
              _releaseJson(
                tagName: 'v2.1.0',
                body: '## v2.1.0\n\n### Novidades\n\n   ',
              ),
              _releaseJson(tagName: 'v2.0.1', body: null),
            ],
            headers: const {},
          ),
        });

        final dio = Dio()..httpClientAdapter = adapter;
        final service = UpdateService(
          dio: dio,
          feedUrl: url,
          packageInfoLoader: () async => PackageInfo(
            appName: 'Workshop App',
            packageName: 'workshop',
            version: '2.0.0',
            buildNumber: '1',
          ),
        );

        final info = _infoOf(await service.checkForUpdates());

        expect(info, isNotNull);
        expect(info!.releaseHistory, hasLength(3));
        expect(
          info.releaseHistory[0].notes,
          '- Novo relatório\n\nCorreções\n\n- Ajuste no filtro',
        );
        expect(info.releaseHistory[1].notes, 'Sem notas de atualização');
        expect(info.releaseHistory[2].notes, 'Sem notas de atualização');
      },
    );

    test(
      'paginates via Link header and stops once currentVersion is reached',
      () async {
        const page1 =
            'https://api.github.com/repos/org/repo/releases?per_page=50';
        const page2 =
            'https://api.github.com/repos/org/repo/releases?per_page=50&page=2';
        const page3 =
            'https://api.github.com/repos/org/repo/releases?per_page=50&page=3';

        final adapter = _DynamicFeedAdapter({
          page1: (
            body: [
              _releaseJson(tagName: 'v1.4.0', body: 'Notas 1.4'),
              _releaseJson(tagName: 'v1.3.0', body: 'Notas 1.3'),
            ],
            headers: {
              'link': ['<$page2>; rel="next", <$page3>; rel="last"'],
            },
          ),
          page2: (
            body: [
              _releaseJson(tagName: 'v1.2.0', body: 'Notas 1.2'),
              _releaseJson(tagName: 'v1.1.0', body: 'Notas 1.1'),
            ],
            headers: {
              'link': ['<$page3>; rel="next"'],
            },
          ),
          page3: (
            body: [_releaseJson(tagName: 'v1.0.0', body: 'Notas 1.0')],
            headers: const {},
          ),
        });

        final dio = Dio()..httpClientAdapter = adapter;
        final service = UpdateService(
          dio: dio,
          feedUrl: page1,
          packageInfoLoader: () async => PackageInfo(
            appName: 'Workshop App',
            packageName: 'workshop',
            version: '1.1.0',
            buildNumber: '1',
          ),
        );

        final info = _infoOf(await service.checkForUpdates());

        expect(info, isNotNull);
        expect(adapter.requestedUrls, [page1, page2]);
        expect(info!.hasTruncatedHistory, isFalse);
        expect(info.releaseHistory.map((e) => e.version).toList(), [
          '1.4.0',
          '1.3.0',
          '1.2.0',
        ]);
      },
    );

    test(
      'caps pagination at 3 pages and marks hasTruncatedHistory when more pages remain',
      () async {
        const page1 =
            'https://api.github.com/repos/org/repo/releases?per_page=50';
        const page2 =
            'https://api.github.com/repos/org/repo/releases?per_page=50&page=2';
        const page3 =
            'https://api.github.com/repos/org/repo/releases?per_page=50&page=3';
        const page4 =
            'https://api.github.com/repos/org/repo/releases?per_page=50&page=4';

        final adapter = _DynamicFeedAdapter({
          page1: (
            body: [_releaseJson(tagName: 'v1.5.0', body: 'Notas 1.5')],
            headers: {
              'link': ['<$page2>; rel="next"'],
            },
          ),
          page2: (
            body: [_releaseJson(tagName: 'v1.4.0', body: 'Notas 1.4')],
            headers: {
              'link': ['<$page3>; rel="next"'],
            },
          ),
          page3: (
            body: [_releaseJson(tagName: 'v1.3.0', body: 'Notas 1.3')],
            headers: {
              'link': ['<$page4>; rel="next"'],
            },
          ),
          page4: (
            body: [_releaseJson(tagName: 'v1.2.0', body: 'Notas 1.2')],
            headers: const {},
          ),
        });

        final dio = Dio()..httpClientAdapter = adapter;
        final service = UpdateService(
          dio: dio,
          feedUrl: page1,
          packageInfoLoader: () async => PackageInfo(
            appName: 'Workshop App',
            packageName: 'workshop',
            version: '1.0.0',
            buildNumber: '1',
          ),
        );

        final info = _infoOf(await service.checkForUpdates());

        expect(info, isNotNull);
        expect(adapter.requestedUrls, [page1, page2, page3]);
        expect(info!.hasTruncatedHistory, isTrue);
        expect(info.releaseHistory.map((e) => e.version).toList(), [
          '1.5.0',
          '1.4.0',
          '1.3.0',
        ]);
      },
    );
  });

  group('UpdateService update channels', () {
    Map<String, dynamic> pre(String tag, {bool draft = false}) =>
        _releaseJson(tagName: tag, prerelease: true, draft: draft);
    Map<String, dynamic> published(String tag) => _releaseJson(tagName: tag);

    Future<UpdateInfo?> check(
      String installedTag,
      List<Map<String, dynamic>> releases, {
      String packageVersion = '2.7.0',
      bool fromGithub = false,
    }) async {
      final service = UpdateService(
        dio: testDio(StubHttpClientAdapter.json(data: releases)),
        feedUrl: fromGithub ? '' : 'https://example.com/releases.json',
        githubOwner: fromGithub ? 'org' : '',
        githubRepo: fromGithub ? 'repo' : '',
        releaseTag: installedTag,
        isAndroid: false,
        packageInfoLoader: () async => PackageInfo(
          appName: 'Workshop App',
          packageName: 'workshop',
          version: packageVersion,
          buildNumber: '1',
        ),
      );
      return _infoOf(await service.checkForUpdates());
    }

    List<String> historyOf(UpdateInfo? info) => [
      for (final entry in info!.releaseHistory) entry.version,
    ];

    for (final tag in ['', 'v2.6.0', 'v2.6.0-test', 'v2.6.0-test-qa']) {
      group('stable, installed "$tag"', () {
        test('offers only the final release', () async {
          final info = await check(tag, packageVersion: '2.6.0', [
            pre('v2.8.0-rc.1'),
            pre('v2.8.0-rc.1-qa'),
            published('v2.7.0'),
            published('v2.6.0'),
          ]);

          expect(info?.currentVersion, '2.6.0');
          expect(info?.latestVersion, '2.7.0');
          expect(info?.hasUpdate, isTrue);
          expect(historyOf(info), ['2.7.0']);
        });

        test('has no update when only RCs are newer', () async {
          final info = await check(tag, packageVersion: '2.6.0', [
            pre('v2.7.0-rc.2'),
            pre('v2.7.0-rc.2-qa'),
            published('v2.6.0'),
          ]);

          expect(info?.latestVersion, '2.6.0');
          expect(info?.hasUpdate, isFalse);
        });
      });
    }

    test('tags that only resemble an RC stay on the stable channel', () {
      for (final tag in [
        'v2.7.0-rc.',
        'v2.7.0-rc.x',
        'v2.7.0-rc.1-test',
        'v2.7.0-rc.1-qa-2',
        '2.7.0-rc.1',
        'xv2.7.0-rc.1',
        'v2.7.0-rc.1\n',
      ]) {
        expect(
          UpdateChannel.fromTag(tag),
          UpdateChannel.stable,
          reason: '"$tag"',
        );
      }
    });

    group('rc', () {
      for (final fromGithub in [true, false]) {
        final source = fromGithub ? 'GitHub' : 'UPDATE_FEED_URL';
        test('offers a newer RC of the same version ($source)', () async {
          final info = await check('v2.7.0-rc.2', fromGithub: fromGithub, [
            pre('v2.7.0-rc.10'),
            pre('v2.7.0-rc.2'),
          ]);

          expect(info?.currentVersion, '2.7.0-rc.2');
          expect(info?.latestVersion, '2.7.0-rc.10');
          expect(info?.hasUpdate, isTrue);
        });
      }

      test('ignores newer QA RCs and other pre-releases', () async {
        final info = await check('v2.7.0-rc.2', [
          pre('v2.9.0-test'),
          pre('v2.9.0-rc.1-test'),
          pre('v2.8.0-rc.1-qa'),
          pre('v2.7.0-rc.3'),
        ]);

        expect(info?.latestVersion, '2.7.0-rc.3');
        expect(historyOf(info), ['2.7.0-rc.3']);
      });

      test('offers the final release of the same version', () async {
        final info = await check('v2.7.0-rc.2', [
          pre('v2.7.0-rc.3'),
          published('v2.7.0'),
          pre('v2.7.0-rc.2'),
        ]);

        expect(info?.latestVersion, '2.7.0');
        expect(info?.hasUpdate, isTrue);
      });

      test('offers the highest version among RCs and finals', () async {
        final info = await check('v2.7.0-rc.2', [
          published('v2.7.0'),
          pre('v2.8.0-rc.1'),
          published('v2.7.1'),
        ]);

        expect(info?.latestVersion, '2.8.0-rc.1');
      });

      test('has no update when the RCs are the same or older', () async {
        final info = await check('v2.7.0-rc.2', [
          pre('v2.7.0-rc.2'),
          pre('v2.7.0-rc.1'),
          published('v2.6.0'),
        ]);

        expect(info?.latestVersion, '2.7.0-rc.2');
        expect(info?.hasUpdate, isFalse);
        expect(info?.releaseHistory, isEmpty);
      });

      test('never offers an RC tag that is a draft or not a pre-release, nor '
          'a final tag marked as pre-release', () async {
        final info = await check('v2.7.0-rc.2', [
          published('v2.7.0-rc.5'),
          pre('v2.7.0-rc.4', draft: true),
          pre('v2.8.0'),
          pre('v2.7.0-rc.3'),
        ]);

        expect(historyOf(info), ['2.7.0-rc.3']);
      });

      test('history has only accepted versions newer than the installed '
          'one', () async {
        final info = await check('v2.7.0-rc.2', [
          pre('v2.8.0-rc.1-qa'),
          pre('v2.8.0-test'),
          pre('v2.8.0-rc.1'),
          published('v2.7.0'),
          pre('v2.7.0-rc.3'),
          pre('v2.7.0-rc.3-qa'),
          pre('v2.7.0-rc.2'),
          pre('v2.7.0-rc.1'),
          published('v2.6.0'),
        ]);

        expect(historyOf(info), ['2.8.0-rc.1', '2.7.0', '2.7.0-rc.3']);
      });

      test('stops paginating at the installed RC', () async {
        const page1 = 'https://example.com/releases.json';
        const page2 = '$page1?page=2';
        const page3 = '$page1?page=3';
        final adapter = _DynamicFeedAdapter({
          page1: (
            body: [pre('v2.7.0-rc.3')],
            headers: {
              'link': ['<$page2>; rel="next"'],
            },
          ),
          page2: (
            body: [pre('v2.7.0-rc.2')],
            headers: {
              'link': ['<$page3>; rel="next"'],
            },
          ),
          page3: (body: [pre('v2.7.0-rc.1')], headers: const {}),
        });
        final service = UpdateService(
          dio: testDio(adapter),
          feedUrl: page1,
          releaseTag: 'v2.7.0-rc.2',
          isAndroid: false,
        );

        final info = _infoOf(await service.checkForUpdates());

        expect(adapter.requestedUrls, [page1, page2]);
        expect(historyOf(info), ['2.7.0-rc.3']);
      });
    });

    group('rcQa', () {
      test('offers a newer QA RC, comparing its number', () async {
        final info = await check('v2.7.0-rc.2-qa', [
          pre('v2.7.0-rc.10-qa'),
          pre('v2.7.0-rc.2-qa'),
        ]);

        expect(info?.currentVersion, '2.7.0-rc.2-qa');
        expect(info?.latestVersion, '2.7.0-rc.10-qa');
        expect(info?.hasUpdate, isTrue);
      });

      test('has no update when the published QA RC is older', () async {
        final info = await check('v2.7.0-rc.10-qa', [pre('v2.7.0-rc.2-qa')]);

        expect(info?.latestVersion, '2.7.0-rc.2-qa');
        expect(info?.hasUpdate, isFalse);
        expect(info?.releaseHistory, isEmpty);
      });

      test('ignores newer finals and production RCs', () async {
        final info = await check('v2.7.0-rc.2-qa', [
          published('v2.9.0'),
          pre('v2.9.0-rc.1'),
          published('v2.9.0-rc.2-qa'),
          pre('v2.7.0-rc.4-qa', draft: true),
          pre('v2.7.0-rc.3-qa'),
          pre('v2.7.0-rc.2-qa'),
        ]);

        expect(info?.latestVersion, '2.7.0-rc.3-qa');
        expect(historyOf(info), ['2.7.0-rc.3-qa']);
      });

      test('has no update for the same tag', () async {
        final info = await check('v2.7.0-rc.2-qa', [
          published('v2.7.0'),
          pre('v2.7.0-rc.2-qa'),
        ]);

        expect(info?.latestVersion, '2.7.0-rc.2-qa');
        expect(info?.hasUpdate, isFalse);
      });
    });

    for (final (tag, expected) in [
      ('v2.6.0', '2.7.0'),
      ('v2.6.0-rc.1-qa', '2.6.0-rc.2-qa'),
    ]) {
      test('"$tag" keeps paginating past a page of other channels', () async {
        const page1 = 'https://example.com/releases.json';
        const page2 = '$page1?page=2';
        final adapter = _DynamicFeedAdapter({
          page1: (
            body: [pre('v2.8.0-rc.2'), pre('v2.8.0-rc.1')],
            headers: {
              'link': ['<$page2>; rel="next"'],
            },
          ),
          page2: (
            body: [published('v2.7.0'), pre('v2.6.0-rc.2-qa')],
            headers: const {},
          ),
        });
        final service = UpdateService(
          dio: testDio(adapter),
          feedUrl: page1,
          releaseTag: tag,
          isAndroid: false,
          packageInfoLoader: () async => PackageInfo(
            appName: 'Workshop App',
            packageName: 'workshop',
            version: '2.6.0',
            buildNumber: '1',
          ),
        );

        final info = _infoOf(await service.checkForUpdates());

        expect(adapter.requestedUrls, [page1, page2]);
        expect(info?.latestVersion, expected);
        expect(info?.hasUpdate, isTrue);
      });
    }

    test('logs the channel when the check starts', () async {
      final sink = _MemorySink();
      AppLogger.setSinkForTesting(sink);
      addTearDown(() => AppLogger.setSinkForTesting(const NoopLogSink()));

      await check('v2.7.0-rc.2-qa', []);

      expect(
        sink.lines.first,
        contains('Check started: channel=rcQa current=2.7.0-rc.2-qa'),
      );
    });
  });

  group('UpdateService.checkForUpdates result', () {
    late _MemorySink sink;

    setUp(() {
      sink = _MemorySink();
      AppLogger.setSinkForTesting(sink);
    });

    tearDown(() => AppLogger.setSinkForTesting(const NoopLogSink()));

    UpdateService serviceWith(HttpClientAdapter adapter, {String? feed}) =>
        UpdateService(
          dio: Dio()..httpClientAdapter = adapter,
          feedUrl: feed ?? 'https://api.github.com/repos/o/r/releases',
          packageInfoLoader: () async => PackageInfo(
            appName: 'Workshop App',
            packageName: 'workshop',
            version: '1.0.0',
            buildNumber: '1',
          ),
        );

    test('is disabled when no feed is configured', () async {
      final result = await serviceWith(
        _OfflineAdapter(),
        feed: '',
      ).checkForUpdates();

      expect(result, isA<UpdateCheckDisabled>());
    });

    test('reports GitHub rate limit (403 with no remaining quota)', () async {
      final result = await serviceWith(
        _StatusAdapter(
          403,
          headers: {
            'x-ratelimit-remaining': ['0'],
            'x-ratelimit-reset': ['1795536000'],
          },
        ),
      ).checkForUpdates();

      expect(result, isA<UpdateCheckFailed>());
      final failed = result as UpdateCheckFailed;
      expect(failed.reason, UpdateCheckFailureReason.rateLimited);
      expect(failed.statusCode, 403);
      expect(
        sink.lines.last,
        contains(
          'Check failed: rate limited status=403 remaining=0 '
          'resetAt=2026-11-24T16:00:00.000Z',
        ),
      );
    });

    test('reports 429 as rate limit', () async {
      final result = await serviceWith(_StatusAdapter(429)).checkForUpdates();

      expect(
        (result as UpdateCheckFailed).reason,
        UpdateCheckFailureReason.rateLimited,
      );
    });

    test('a 403 with quota left is a bad status, not rate limit', () async {
      final result = await serviceWith(
        _StatusAdapter(
          403,
          headers: {
            'x-ratelimit-remaining': ['42'],
          },
        ),
      ).checkForUpdates();

      final failed = result as UpdateCheckFailed;
      expect(failed.reason, UpdateCheckFailureReason.badStatus);
      expect(failed.statusCode, 403);
      expect(sink.lines.last, contains('Check failed: status=403'));
    });

    test('reports server errors as bad status', () async {
      final result = await serviceWith(_StatusAdapter(502)).checkForUpdates();

      final failed = result as UpdateCheckFailed;
      expect(failed.reason, UpdateCheckFailureReason.badStatus);
      expect(failed.statusCode, 502);
    });

    test('reports network failures and logs them', () async {
      final result = await serviceWith(_OfflineAdapter()).checkForUpdates();

      expect(
        (result as UpdateCheckFailed).reason,
        UpdateCheckFailureReason.network,
      );
      expect(
        sink.lines.last,
        contains('WARNING [Update] Check failed: network type=connectionError'),
      );
    });

    test('completes with no info when the feed has no release', () async {
      const url = 'https://example.com/releases';
      final result = await serviceWith(
        _DynamicFeedAdapter({url: (body: <Object>[], headers: {})}),
        feed: url,
      ).checkForUpdates();

      expect(result, isA<UpdateCheckCompleted>());
      expect((result as UpdateCheckCompleted).info, isNull);
    });
  });

  group('UpdateService.checkForUpdates on Android', () {
    const digest =
        'sha256:ABCDEF0123456789abcdef0123456789abcdef0123456789abcdef0123456789';

    Map<String, dynamic> release(
      String tag, {
      bool apk = true,
      bool prerelease = false,
      Object? apkDigest = digest,
    }) {
      Map<String, dynamic> asset(String name, Object? digest) => {
        'name': name,
        'browser_download_url': 'https://example.com/$tag/$name',
        'digest': digest,
      };
      return {
        ..._releaseJson(tagName: tag, body: tag, prerelease: prerelease),
        'assets': [
          asset('Setup.exe', 'sha256:${'1' * 64}'),
          asset('Setup.exe.sha256', 'sha256:${'2' * 64}'),
          if (apk) asset('App.apk', apkDigest),
        ],
      };
    }

    UpdateService serviceFor(
      List<Map<String, dynamic>> releases, {
      String tag = '',
      bool isAndroid = true,
      bool isWindows = false,
    }) => UpdateService(
      dio: testDio(StubHttpClientAdapter.json(data: releases)),
      feedUrl: 'https://example.com/releases.json',
      releaseTag: tag,
      isAndroid: isAndroid,
      isWindows: isWindows,
      packageInfoLoader: () async => PackageInfo(
        appName: 'Workshop App',
        packageName: 'workshop',
        version: '2.6.0',
        buildNumber: '1',
      ),
    );

    test('offers the .apk with the hash from its digest', () async {
      final service = serviceFor([release('v2.7.0')]);

      final info = _infoOf(await service.checkForUpdates());

      expect(info?.hasUpdate, isTrue);
      expect(info?.downloadUrl, 'https://example.com/v2.7.0/App.apk');
      expect(info?.apkSha256, digest.substring(7).toLowerCase());
      expect(info?.checksumUrl, isNull);
      expect(service.canInstall(info!), isTrue);
    });

    test('ignores newer releases without an .apk, also in the '
        'history', () async {
      final info = _infoOf(
        await serviceFor([
          release('v2.9.0', apk: false),
          release('v2.8.0'),
          release('v2.7.1', apk: false),
          release('v2.7.0'),
        ]).checkForUpdates(),
      );

      expect(info?.latestVersion, '2.8.0');
      expect(info?.releaseHistory.map((e) => e.version), ['2.8.0', '2.7.0']);
    });

    test('finds nothing when no release has an .apk', () async {
      final info = _infoOf(
        await serviceFor([release('v2.7.0', apk: false)]).checkForUpdates(),
      );

      expect(info, isNull);
    });

    for (final (tag, expected) in [
      ('v2.6.0', '2.7.0'),
      ('v2.6.0-rc.1', '2.8.0-rc.1'),
      ('v2.6.0-rc.1-qa', '2.9.0-rc.1-qa'),
    ]) {
      test('"$tag" follows its channel', () async {
        final info = _infoOf(
          await serviceFor([
            release('v2.9.0-rc.1-qa', prerelease: true),
            release('v2.8.0-rc.1', prerelease: true),
            release('v2.7.0'),
          ], tag: tag).checkForUpdates(),
        );

        expect(info?.latestVersion, expected);
        expect(info?.hasUpdate, isTrue);
      });
    }

    for (final bad in [
      null,
      '',
      42,
      'a' * 64,
      'sha256:${'a' * 63}',
      'sha256:${'a' * 65}',
      'sha256:${'g' * 64}',
      'sha512:${'a' * 64}',
    ]) {
      test('offers only the browser when the digest is "$bad"', () async {
        final service = serviceFor([release('v2.7.0', apkDigest: bad)]);

        final info = _infoOf(await service.checkForUpdates());

        expect(info?.hasUpdate, isTrue);
        expect(info?.downloadUrl, 'https://example.com/v2.7.0/App.apk');
        expect(info?.apkSha256, isNull);
        expect(service.canInstall(info!), isFalse);
      });
    }

    test('Windows still takes the .exe and its .sha256', () async {
      final service = serviceFor(
        [release('v2.7.0')],
        isAndroid: false,
        isWindows: true,
      );

      final info = _infoOf(await service.checkForUpdates());

      expect(info?.downloadUrl, 'https://example.com/v2.7.0/Setup.exe');
      expect(info?.checksumUrl, 'https://example.com/v2.7.0/Setup.exe.sha256');
      expect(info?.apkSha256, isNull);
      expect(service.canInstall(info!), isTrue);
      expect(service.canCancelInstall, isFalse);
    });

    test('Linux keeps offering only the browser', () async {
      final service = serviceFor([release('v2.7.0')], isAndroid: false);

      final info = _infoOf(await service.checkForUpdates());

      expect(info?.downloadUrl, 'https://example.com/v2.7.0/Setup.exe');
      expect(service.canInstall(info!), isFalse);
    });
  });

  group('UpdateService release notes', () {
    Future<String> notesFor(String body) async {
      const url = 'https://example.com/latest.json';
      final adapter = _DynamicFeedAdapter({
        url: (body: _releaseJson(tagName: 'v2.0.0', body: body), headers: {}),
      });
      final service = UpdateService(
        dio: Dio()..httpClientAdapter = adapter,
        feedUrl: url,
        packageInfoLoader: () async => PackageInfo(
          appName: 'Workshop App',
          packageName: 'workshop',
          version: '1.0.0',
          buildNumber: '1',
        ),
      );
      final info = _infoOf(await service.checkForUpdates());
      return info!.releaseNotes;
    }

    test('keeps underscores inside names', () async {
      expect(
        await notesFor('- Corrige device_customer_id e update_service.dart'),
        '- Corrige device_customer_id e update_service.dart',
      );
      expect(
        await notesFor('- Usa MAX__SIZE e A_B_C'),
        '- Usa MAX__SIZE e A_B_C',
      );
    });

    test('still strips underscore emphasis', () async {
      expect(
        await notesFor('- _Importante_: veja __aqui__ (ação_rápida)'),
        '- Importante: veja aqui (ação_rápida)',
      );
    });
  });

  group('UpdateService.downloadAndInstall', () {
    test('verifies SHA-256, launches installer, and exits on match', () async {
      final tempDir = await Directory.systemTemp.createTemp('update_test_ok_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final exeBytes = Uint8List.fromList(utf8.encode('fake-installer-binary'));
      final expectedHash = sha256.convert(exeBytes).toString();
      final dio = Dio()
        ..httpClientAdapter = _FakeUpdateAdapter(
          exeBytes: exeBytes,
          sha256Body: '$expectedHash  Workshop App-Setup-1.5.3.exe',
        );

      String? launchedPath;
      var exited = false;
      final stages = <UpdateInstallStage>[];
      final progresses = <double?>[];

      final service = UpdateService(
        dio: dio,
        tempDirectory: tempDir,
        isWindows: true,
        installerLauncher: (path) async {
          launchedPath = path;
        },
        onExit: () => exited = true,
      );

      await service.downloadAndInstall(
        _makeInfo(
          latest: '1.5.3',
          current: '1.5.2',
          checksumUrl: 'https://example.com/setup.exe.sha256',
        ),
        onProgress: progresses.add,
        onStageChange: stages.add,
      );

      expect(launchedPath, isNotNull);
      expect(File(launchedPath!).existsSync(), isTrue);
      expect(exited, isTrue);
      expect(stages, [
        UpdateInstallStage.downloading,
        UpdateInstallStage.verifying,
        UpdateInstallStage.launching,
      ]);
      expect(progresses.last, 1.0);
    });

    test(
      'deletes downloaded file and aborts when SHA-256 mismatches',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'update_test_bad_',
        );
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final exeBytes = Uint8List.fromList(utf8.encode('tampered-binary'));
        final wrongHash = '0' * 64;
        final dio = Dio()
          ..httpClientAdapter = _FakeUpdateAdapter(
            exeBytes: exeBytes,
            sha256Body: '$wrongHash  setup.exe',
          );

        var launched = false;
        var exited = false;
        final service = UpdateService(
          dio: dio,
          tempDirectory: tempDir,
          isWindows: true,
          installerLauncher: (_) async => launched = true,
          onExit: () => exited = true,
        );

        await expectLater(
          service.downloadAndInstall(
            _makeInfo(
              latest: '1.5.3',
              current: '1.5.2',
              checksumUrl: 'https://example.com/setup.exe.sha256',
            ),
          ),
          throwsA(isA<UpdateInstallException>()),
        );

        expect(launched, isFalse);
        expect(exited, isFalse);
        expect(tempDir.listSync(), isEmpty);
      },
    );
  });

  group('UpdateService.downloadAndInstall on Android', () {
    final apkBytes = Uint8List.fromList(utf8.encode('fake-apk'));
    final apkHash = sha256.convert(apkBytes).toString();

    late Directory tempDir;
    late FakeAndroidUpdatePlatform platform;
    late StubHttpClientAdapter adapter;
    late bool exited;
    late List<UpdateInstallStage> stages;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('update_test_apk_');
      platform = FakeAndroidUpdatePlatform(
        Directory('${tempDir.path}/app_update'),
      );
      exited = false;
      stages = [];
    });

    tearDown(() => tempDir.delete(recursive: true));

    ResponseBody apkResponse(Stream<Uint8List> body) => ResponseBody(
      body,
      200,
      headers: {
        Headers.contentLengthHeader: ['${apkBytes.length}'],
      },
    );

    UpdateService createService({StubResponseHandler? respond}) {
      adapter = StubHttpClientAdapter(
        respond ?? (_) async => apkResponse(Stream.value(apkBytes)),
      );
      return UpdateService(
        dio: testDio(
          adapter,
          validateStatus: (status) => status != null && status < 400,
        ),
        isAndroid: true,
        isWindows: false,
        androidPlatform: platform,
        installerLauncher: (_) async => fail('Windows installer launched'),
        onExit: () => exited = true,
      );
    }

    UpdateInfo info({String? hash}) => UpdateInfo(
      latestVersion: '2.7.0',
      currentVersion: '2.6.0',
      downloadUrl: 'https://example.com/App.apk',
      apkSha256: hash,
      releaseNotes: 'notes',
      publishedAt: DateTime(2026, 12, 15),
    );

    Future<void> install(
      UpdateService service, {
      String? hash,
      UpdateInstallCancellation? cancellation,
      void Function(double? progress)? onProgress,
    }) => service.downloadAndInstall(
      info(hash: hash ?? apkHash),
      cancellation: cancellation,
      onStageChange: stages.add,
      onProgress: onProgress,
    );

    Matcher failsWith(String message) => throwsA(
      isA<UpdateInstallException>().having(
        (e) => e.message,
        'message',
        message,
      ),
    );
    final isCancelled = throwsA(isA<UpdateInstallCancelledException>());

    List<FileSystemEntity> leftovers() => platform.directory.existsSync()
        ? platform.directory.listSync()
        : const [];

    /// Download parado no meio: metade dos bytes já chegou.
    StreamController<Uint8List> stalledBody() {
      final body = StreamController<Uint8List>();
      addTearDown(body.close);
      body.add(Uint8List.sublistView(apkBytes, 0, 4));
      return body;
    }

    test('permission, download, verification and installer, without '
        'exiting the app', () async {
      final progress = <double?>[];
      final service = createService(
        respond: (_) async {
          platform.calls.add('download');
          return apkResponse(Stream.value(apkBytes));
        },
      );

      await install(service, onProgress: progress.add);

      expect(platform.calls, [
        'permission',
        'download',
        'foreground',
        'installer',
      ]);
      expect(stages, UpdateInstallStage.values);
      expect(progress.last, 1.0);
      final apk = File(platform.openedPaths.single);
      expect(apk.parent.path, platform.directory.path);
      expect(apk.path, endsWith('.apk'));
      expect(apk.readAsBytesSync(), apkBytes);
      expect(exited, isFalse);
    });

    test('a wrong hash deletes the file and never opens the '
        'installer', () async {
      await expectLater(
        install(createService(), hash: '0' * 64),
        failsWith('O arquivo baixado falhou na verificação de integridade'),
      );

      expect(platform.openedPaths, isEmpty);
      expect(leftovers(), isEmpty);
    });

    test('without a valid digest nothing is asked or downloaded', () async {
      await expectLater(
        createService().downloadAndInstall(info()),
        throwsA(isA<UpdateInstallException>()),
      );

      expect(platform.calls, isEmpty);
      expect(adapter.requests, isEmpty);
    });

    test('a denied permission stops before the download', () async {
      platform.onEnsurePermission = () async => false;

      await expectLater(
        install(createService()),
        failsWith('Permissão para instalar apps não concedida'),
      );

      expect(adapter.requests, isEmpty);
      expect(platform.openedPaths, isEmpty);
    });

    test('downloads only after the user comes back with the permission '
        'granted', () async {
      final permission = Completer<bool>();
      platform.onEnsurePermission = () => permission.future;
      final service = createService();

      final running = install(service);
      await pumpEventQueue();
      expect(adapter.requests, isEmpty);

      permission.complete(true);
      await running;
      expect(adapter.requests, hasLength(1));
      expect(platform.openedPaths, hasLength(1));
    });

    test('a permission screen that fails to open has a short '
        'message', () async {
      platform.onEnsurePermission = () async =>
          throw PlatformException(code: 'error');

      await expectLater(
        install(createService()),
        failsWith('Não foi possível pedir a permissão para instalar'),
      );
      expect(adapter.requests, isEmpty);
    });

    for (final (name, respond) in <(String, StubResponseHandler)>[
      ('HTTP 404', (_) async => ResponseBody.fromString('', 404)),
      (
        'no connection',
        (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
        ),
      ),
    ]) {
      test('a download error has a short message ($name)', () async {
        await expectLater(
          install(createService(respond: respond)),
          failsWith('Falha ao baixar a atualização'),
        );

        expect(platform.openedPaths, isEmpty);
        expect(leftovers(), isEmpty);
      });
    }

    test('a connection lost mid-download removes the partial file', () async {
      final body = stalledBody();
      final started = Completer<void>();
      final running = install(
        createService(respond: (_) async => apkResponse(body.stream)),
        onProgress: (_) => started.complete(),
      );
      await started.future;
      expect(leftovers(), hasLength(1));

      body.addError(const SocketException('lost'));
      await expectLater(running, failsWith('Falha ao baixar a atualização'));
      expect(leftovers(), isEmpty);
    });

    test('an installer that does not open has a short message', () async {
      platform.installerError = PlatformException(code: 'no_installer');

      await expectLater(
        install(createService()),
        failsWith('Não foi possível abrir o instalador do Android'),
      );
      expect(leftovers(), isEmpty);
    });

    test('cancelling mid-download removes the partial file and never opens '
        'the installer', () async {
      final body = stalledBody();
      final started = Completer<void>();
      final cancellation = UpdateInstallCancellation();
      final running = install(
        createService(respond: (_) async => apkResponse(body.stream)),
        cancellation: cancellation,
        onProgress: (_) => started.complete(),
      );
      await started.future;
      expect(leftovers(), hasLength(1));

      cancellation.cancel();
      await expectLater(running, isCancelled);
      await pumpEventQueue();

      expect(body.hasListener, isFalse, reason: 'the transfer must stop');
      expect(leftovers(), isEmpty);
      expect(platform.openedPaths, isEmpty);
      expect(platform.screenOn, [true, false]);
    });

    test('keeps the screen on during the download and releases it', () async {
      final body = stalledBody();
      final started = Completer<void>();
      final running = install(
        createService(respond: (_) async => apkResponse(body.stream)),
        onProgress: (_) => started.complete(),
      );
      await started.future;
      expect(platform.screenOn, [true]);

      body.addError(const SocketException('lost'));
      await expectLater(running, failsWith('Falha ao baixar a atualização'));
      expect(platform.screenOn, [true, false]);
    });

    test('installs even when the screen cannot be kept on', () async {
      platform.keepScreenOnError = PlatformException(code: 'error');

      await install(createService());

      expect(platform.screenOn, [true, false]);
      expect(platform.openedPaths, hasLength(1));
    });

    test('cancelling on the permission screen never downloads', () async {
      final permission = Completer<bool>();
      platform.onEnsurePermission = () => permission.future;
      final cancellation = UpdateInstallCancellation();
      final running = install(createService(), cancellation: cancellation);
      await pumpEventQueue();

      cancellation.cancel();
      await expectLater(running, isCancelled);
      permission.complete(true);
      await pumpEventQueue();

      expect(adapter.requests, isEmpty);
      expect(platform.openedPaths, isEmpty);
    });

    test('in background, the installer waits for the app to come '
        'back', () async {
      final foreground = Completer<void>();
      final waiting = Completer<void>();
      platform.onWaitForeground = () {
        waiting.complete();
        return foreground.future;
      };
      final running = install(createService());
      await waiting.future;
      await pumpEventQueue();
      expect(platform.openedPaths, isEmpty);

      foreground.complete();
      await running;
      expect(platform.openedPaths, hasLength(1));
    });

    test('cancelling while in background never opens the installer', () async {
      final foreground = Completer<void>();
      final waiting = Completer<void>();
      platform.onWaitForeground = () {
        waiting.complete();
        return foreground.future;
      };
      final cancellation = UpdateInstallCancellation();
      final running = install(createService(), cancellation: cancellation);
      await waiting.future;

      cancellation.cancel();
      await expectLater(running, isCancelled);
      foreground.complete();
      await pumpEventQueue();

      expect(platform.openedPaths, isEmpty);
      expect(leftovers(), isEmpty);
    });

    test('a second try works and cleans the previous .apk', () async {
      final service = createService();

      await install(service);
      final first = platform.openedPaths.single;
      expect(File(first).existsSync(), isTrue);
      await install(service);

      expect(platform.openedPaths, hasLength(2));
      expect(leftovers().map((f) => f.path), [platform.openedPaths.last]);
      expect(platform.openedPaths.last, isNot(first));
    });

    test('a newer install cancels the one in progress', () async {
      final body = stalledBody();
      final started = Completer<void>();
      var requests = 0;
      final service = createService(
        respond: (_) async =>
            apkResponse(++requests == 1 ? body.stream : Stream.value(apkBytes)),
      );
      final older = install(service, onProgress: (_) => started.complete());
      final olderFails = expectLater(older, isCancelled);
      await started.future;

      await install(service);
      await olderFails;

      expect(platform.openedPaths, hasLength(1));
      expect(leftovers().map((f) => f.path), platform.openedPaths);
      // The older one releases the screen before the newer one holds it.
      expect(platform.screenOn, [true, false, true, false]);
    });
  });

  group('UpdateDialog', () {
    testWidgets('shows browser fallback when silent install fails', (
      tester,
    ) async {
      var browserOpened = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdateDialog(
              updateInfo: _makeInfo(
                latest: '1.5.3',
                current: '1.5.2',
                checksumUrl: 'https://example.com/setup.exe.sha256',
              ),
              onDownload: () => browserOpened = true,
              onSilentInstall: ({onProgress, onStageChange}) async {
                throw const UpdateInstallException('Falha de rede');
              },
            ),
          ),
        ),
      );

      expect(find.text('Atualizar Agora'), findsOneWidget);
      await tester.tap(find.text('Atualizar Agora'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Falha de rede'), findsOneWidget);
      expect(find.text('Abrir no Navegador'), findsOneWidget);

      await tester.tap(find.text('Abrir no Navegador'));
      await tester.pumpAndSettle();
      expect(browserOpened, isTrue);
    });
  });
}
