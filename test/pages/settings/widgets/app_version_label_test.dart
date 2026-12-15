import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:flutter_workshop_front/core/logging/log_sink.dart';
import 'package:flutter_workshop_front/pages/settings/widgets/app_version_label.dart';
import 'package:package_info_plus/package_info_plus.dart';

PackageInfo _info(String version) => PackageInfo(
  appName: 'Workshop',
  packageName: 'br.com.workshop',
  version: version,
  buildNumber: '1',
);

class _MemorySink implements LogSink {
  final List<String> lines = [];

  @override
  String? get directoryPath => null;

  @override
  void write(String line) => lines.add(line);

  @override
  Future<void> flush() async {}
}

Widget _host(Future<PackageInfo> Function() loader) => MaterialApp(
  home: Scaffold(body: AppVersionLabel(loader: loader)),
);

void main() {
  late _MemorySink sink;
  late bool originalMirror;

  setUp(() {
    sink = _MemorySink();
    originalMirror = AppLogger.mirrorToConsole;
    AppLogger.mirrorToConsole = false;
    AppLogger.setSinkForTesting(sink);
  });

  tearDown(() {
    AppLogger.mirrorToConsole = originalMirror;
    AppLogger.setSinkForTesting(const NoopLogSink());
  });

  group('AppVersionLabel', () {
    testWidgets('mostra a versão instalada com o identificador da tela', (
      tester,
    ) async {
      await tester.pumpWidget(_host(() async => _info('2.4.0')));
      await tester.pump();

      expect(find.text('Versão 2.4.0'), findsOneWidget);
      expect(find.bySemanticsIdentifier('settings.appVersion'), findsOneWidget);
    });

    for (final (tag, label) in [
      ('v2.7.0', 'Versão 2.7.0'),
      ('v2.7.0-rc.2', 'Versão 2.7.0-rc.2'),
      ('v2.7.0-rc.2-qa', 'Versão 2.7.0-rc.2-qa'),
    ]) {
      testWidgets('build da tag $tag mostra a versão completa', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AppVersionLabel(
                releaseTag: tag,
                loader: () async => _info('2.7.0'),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text(label), findsOneWidget);
      });
    }

    testWidgets('não mostra nada enquanto a versão carrega', (tester) async {
      final completer = Completer<PackageInfo>();
      await tester.pumpWidget(_host(() => completer.future));
      await tester.pump();

      expect(find.textContaining('Versão'), findsNothing);

      completer.complete(_info('2.4.0'));
      await tester.pumpAndSettle();

      expect(find.text('Versão 2.4.0'), findsOneWidget);
    });

    testWidgets('lê a versão uma única vez, mesmo com a tela reconstruída', (
      tester,
    ) async {
      var calls = 0;
      Future<PackageInfo> loader() async {
        calls++;
        return _info('2.4.0');
      }

      await tester.pumpWidget(_host(loader));
      await tester.pump();
      await tester.pumpWidget(_host(loader));
      await tester.pump();

      expect(calls, 1);
    });

    testWidgets('falha ao ler a versão não quebra a tela e registra o erro', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(() async => throw StateError('plugin indisponível')),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Versão'), findsNothing);
      expect(sink.lines, hasLength(1));
      expect(sink.lines.single, contains('[AppVersion]'));
      expect(sink.lines.single, contains('WARNING'));
    });
  });
}
