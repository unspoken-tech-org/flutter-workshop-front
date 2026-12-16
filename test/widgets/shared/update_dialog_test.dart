import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_workshop_front/core/design/ws_theme.dart';
import 'package:flutter_workshop_front/services/update/update_service.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/shared/update_dialog.dart';

import '../../support/widget_test_harness.dart';

Widget _wrapDialog(UpdateInfo info) {
  return MaterialApp(
    home: Scaffold(
      body: UpdateDialog(updateInfo: info, onDownload: () {}),
    ),
  );
}

void main() {
  group('UpdateDialog cumulative release notes', () {
    testWidgets('renders single-version update dialog without expand toggle', (
      tester,
    ) async {
      final info = UpdateInfo(
        latestVersion: '1.6.0',
        currentVersion: '1.5.0',
        downloadUrl: 'https://example.com/setup.exe',
        releaseNotes: '- Novo recurso único',
        publishedAt: DateTime(2026, 11, 22, 14, 30),
        releaseHistory: [
          ReleaseNoteEntry(
            version: '1.6.0',
            notes: '- Novo recurso único',
            publishedAt: DateTime(2026, 11, 22, 14, 30),
          ),
        ],
      );

      await tester.pumpWidget(_wrapDialog(info));

      expect(find.text('Atualização Disponível'), findsOneWidget);
      expect(find.text('Novidades'), findsOneWidget);
      expect(find.text('v1.6.0'), findsOneWidget);
      expect(find.text('22/11/2026'), findsOneWidget);
      expect(find.text('- Novo recurso único'), findsOneWidget);
      expect(find.text('Mais recente'), findsNothing);
      expect(find.textContaining('Ver mais'), findsNothing);
      expect(
        find.textContaining('Exibindo apenas as versões mais recentes'),
        findsNothing,
      );
    });

    testWidgets('falls back to releaseNotes when releaseHistory is empty', (
      tester,
    ) async {
      final info = UpdateInfo(
        latestVersion: '1.6.0',
        currentVersion: '1.5.0',
        downloadUrl: 'https://example.com/setup.exe',
        releaseNotes: 'Notas legadas',
        publishedAt: DateTime(2026, 11, 22),
      );

      await tester.pumpWidget(_wrapDialog(info));

      expect(find.text('Novidades'), findsOneWidget);
      expect(find.text('Notas legadas'), findsOneWidget);
    });

    testWidgets(
      'renders multi-version dialog with progressive disclosure for >3 versions',
      (tester) async {
        final entries = [
          ReleaseNoteEntry(
            version: '1.5.0',
            notes: 'Notas da 1.5.0',
            publishedAt: DateTime(2026, 11, 22),
          ),
          ReleaseNoteEntry(
            version: '1.4.0',
            notes: 'Notas da 1.4.0',
            publishedAt: DateTime(2026, 11, 20),
          ),
          ReleaseNoteEntry(
            version: '1.3.0',
            notes: 'Notas da 1.3.0',
            publishedAt: DateTime(2026, 11, 18),
          ),
          ReleaseNoteEntry(
            version: '1.2.0',
            notes: 'Notas da 1.2.0',
            publishedAt: DateTime(2026, 11, 16),
          ),
          ReleaseNoteEntry(
            version: '1.1.0',
            notes: 'Notas da 1.1.0',
            publishedAt: DateTime(2026, 11, 14),
          ),
        ];

        final info = UpdateInfo(
          latestVersion: '1.5.0',
          currentVersion: '1.0.0',
          downloadUrl: 'https://example.com/setup.exe',
          releaseNotes: entries.first.notes,
          publishedAt: entries.first.publishedAt,
          releaseHistory: entries,
        );

        await tester.pumpWidget(_wrapDialog(info));

        expect(find.text('Novidades (5 versões)'), findsOneWidget);
        expect(find.text('Mais recente'), findsOneWidget);
        expect(find.text('v1.5.0'), findsOneWidget);
        expect(find.text('v1.4.0'), findsOneWidget);
        expect(find.text('v1.3.0'), findsOneWidget);
        expect(find.text('v1.2.0'), findsNothing);
        expect(find.text('v1.1.0'), findsNothing);
        expect(find.text('Ver mais 2 versões anteriores'), findsOneWidget);

        final expandButton = find.text('Ver mais 2 versões anteriores');
        await tester.ensureVisible(expandButton);
        await tester.pumpAndSettle();
        await tester.tap(expandButton);
        await tester.pumpAndSettle();

        expect(find.text('v1.2.0'), findsOneWidget);
        expect(find.text('v1.1.0'), findsOneWidget);
        final collapseButton = find.text('Mostrar menos');
        expect(collapseButton, findsOneWidget);

        await tester.ensureVisible(collapseButton);
        await tester.pumpAndSettle();
        await tester.tap(collapseButton);
        await tester.pumpAndSettle();

        expect(find.text('v1.2.0'), findsNothing);
        expect(find.text('v1.1.0'), findsNothing);
        expect(find.text('Ver mais 2 versões anteriores'), findsOneWidget);
      },
    );

    testWidgets(
      'shows truncated history notice when hasTruncatedHistory is true',
      (tester) async {
        final info = UpdateInfo(
          latestVersion: '2.0.0',
          currentVersion: '1.0.0',
          downloadUrl: 'https://example.com/setup.exe',
          releaseNotes: 'Notas 2.0.0',
          publishedAt: DateTime(2026, 11, 22),
          releaseHistory: [
            ReleaseNoteEntry(
              version: '2.0.0',
              notes: 'Notas 2.0.0',
              publishedAt: DateTime(2026, 11, 22),
            ),
            ReleaseNoteEntry(
              version: '1.9.0',
              notes: 'Notas 1.9.0',
              publishedAt: DateTime(2026, 11, 20),
            ),
          ],
          hasTruncatedHistory: true,
        );

        await tester.pumpWidget(_wrapDialog(info));

        expect(
          find.text(
            'Exibindo apenas as versões mais recentes. Consulte o GitHub para o histórico completo.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'shows silent install progress and locks actions while installing',
      (tester) async {
        final installCompleter = Completer<void>();
        final info = UpdateInfo(
          latestVersion: '2.0.0',
          currentVersion: '1.0.0',
          downloadUrl: 'https://example.com/setup.exe',
          checksumUrl: 'https://example.com/setup.exe.sha256',
          releaseNotes: 'Notas 2.0.0',
          publishedAt: DateTime(2026, 11, 22),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: WsTheme.light(),
            home: Scaffold(
              body: UpdateDialog(
                updateInfo: info,
                onDownload: () {},
                onSilentInstall: ({onProgress, onStageChange}) async {
                  onStageChange?.call(UpdateInstallStage.downloading);
                  onProgress?.call(0.42);
                  await installCompleter.future;
                },
              ),
            ),
          ),
        );

        await tester.tap(find.bySemanticsIdentifier('updateDialog.download'));
        await tester.pump();

        expect(find.text('Baixando atualização... 42%'), findsOneWidget);
        final progress = tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        );
        expect(progress.value, closeTo(0.42, 0.0001));

        final laterButton = tester.widget<OutlinedButton>(
          find.descendant(
            of: find.bySemanticsIdentifier('updateDialog.later'),
            matching: find.byType(OutlinedButton),
          ),
        );
        expect(laterButton.onPressed, isNull);
        final closeButton = tester.widget<IconButton>(
          find.descendant(
            of: find.bySemanticsIdentifier('updateDialog.close'),
            matching: find.byType(IconButton),
          ),
        );
        expect(closeButton.onPressed, isNull);

        installCompleter.complete();
        await tester.pump();
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'renders up-to-date dialog without release notes or download CTA',
      (tester) async {
        final info = UpdateInfo(
          latestVersion: '1.5.0',
          currentVersion: '1.5.0',
          downloadUrl: 'https://example.com/setup.exe',
          releaseNotes: 'Notas 1.5.0',
          publishedAt: DateTime(2026, 11, 22),
        );

        await tester.pumpWidget(_wrapDialog(info));

        expect(find.text('Você está atualizado'), findsOneWidget);
        expect(find.text('1.5.0'), findsOneWidget);
        expect(find.text('Novidades'), findsNothing);
        expect(find.text('Baixar Atualização'), findsNothing);
        expect(find.text('Atualizar Agora'), findsNothing);
        expect(find.text('Depois'), findsOneWidget);
      },
    );
  });

  group('UpdateDialog.show', () {
    final info = UpdateInfo(
      latestVersion: '2.7.0-rc.10-qa',
      currentVersion: '2.7.0-rc.2-qa',
      downloadUrl: 'https://example.com/App.apk',
      apkSha256: 'a' * 64,
      releaseNotes: 'Notas',
      publishedAt: DateTime(2026, 12, 15, 10, 30),
      releaseHistory: [
        for (final version in ['2.7.0-rc.10-qa', '2.7.0-rc.9-qa'])
          ReleaseNoteEntry(
            version: version,
            notes: 'Notas da $version',
            publishedAt: DateTime(2026, 12, 15),
          ),
      ],
    );

    Future<void> open(
      WidgetTester tester,
      _FakeUpdateService service, {
      Size size = const Size(390, 844),
      double textScale = 1,
      double navigationBar = 0,
    }) async {
      configureDesktopTestViewport(tester, size: size);
      await tester.pumpWidget(
        MaterialApp(
          theme: WsTheme.light(),
          scaffoldMessengerKey: SnackBarUtil().scaffoldKey,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              padding: EdgeInsets.only(bottom: navigationBar),
              viewPadding: EdgeInsets.only(bottom: navigationBar),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => UpdateDialog.show(context, info, service),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    Finder id(String name) => find.bySemanticsIdentifier('updateDialog.$name');

    Future<void> startInstall(WidgetTester tester) async {
      await tester.tap(id('download'));
      await tester.pump();
    }

    testWidgets('no Android, mostra as etapas e libera nova tentativa quando '
        'o instalador abre', (tester) async {
      final service = _FakeUpdateService();
      await open(tester, service);

      await startInstall(tester);
      expect(find.text('Preparando atualização...'), findsOneWidget);

      final run = service.runs.single;
      run.onStageChange(UpdateInstallStage.downloading);
      run.onProgress(0.42);
      await tester.pump();
      expect(find.text('Baixando atualização... 42%'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(
        find.text('Baixando atualização... 42%').hitTestable(),
        findsOneWidget,
      );

      run.result.complete();
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(UpdateDialog), findsOneWidget);

      await startInstall(tester);
      expect(service.runs, hasLength(2));
      service.runs.last.result.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('dois toques começam um só download', (tester) async {
      final service = _FakeUpdateService();
      await open(tester, service);

      await tester.tap(id('download'));
      await tester.tap(id('download'));
      await tester.pump();
      await tester.tap(id('download'), warnIfMissed: false);
      await tester.pump();

      expect(service.runs, hasLength(1));
    });

    for (final (name, close) in <(String, Future<void> Function(WidgetTester))>[
      ('"Depois"', (tester) => tester.tap(id('later'))),
      ('o X', (tester) => tester.tap(id('close'))),
      ('o voltar do sistema', (tester) => tester.binding.handlePopRoute()),
      ('toque fora', (tester) => tester.tapAt(const Offset(5, 5))),
    ]) {
      testWidgets('no Android, fechar com $name cancela na hora', (
        tester,
      ) async {
        final service = _FakeUpdateService();
        await open(tester, service);
        await startInstall(tester);
        final run = service.runs.single;

        await close(tester);
        expect(run.cancellation.isCancelled, isTrue);

        run.result.completeError(const UpdateInstallCancelledException());
        await tester.pumpAndSettle();
        expect(find.byType(UpdateDialog), findsNothing);
      });
    }

    testWidgets('no Android, sair da árvore sem pop também cancela', (
      tester,
    ) async {
      final service = _FakeUpdateService();
      await open(tester, service);
      await startInstall(tester);

      await tester.pumpWidget(const SizedBox());

      expect(service.runs.single.cancellation.isCancelled, isTrue);
    });

    testWidgets('instalação substituída por outra volta ao início sem erro', (
      tester,
    ) async {
      final service = _FakeUpdateService();
      await open(tester, service);
      await startInstall(tester);

      service.runs.single.result.completeError(
        const UpdateInstallCancelledException(),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(
        find.textContaining('Não foi possível instalar automaticamente'),
        findsNothing,
      );
      expect(id('download'), findsOneWidget);
    });

    testWidgets('uma falha encerra o carregamento e abre o .apk no navegador', (
      tester,
    ) async {
      final service = _FakeUpdateService();
      await open(tester, service);
      await startInstall(tester);

      service.runs.single.result.completeError(
        const UpdateInstallException('Falha ao baixar a atualização'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(
        find.textContaining('(Falha ao baixar a atualização)').hitTestable(),
        findsOneWidget,
      );

      await tester.tap(id('openBrowser'));
      await tester.pumpAndSettle();
      expect(service.openedUrls, ['https://example.com/App.apk']);
      expect(service.runs, hasLength(1));
    });

    testWidgets('permissão negada explica o que fazer e pede de novo', (
      tester,
    ) async {
      final service = _FakeUpdateService();
      await open(tester, service);
      await startInstall(tester);

      service.runs.single.result.completeError(
        const UpdatePermissionDeniedException(),
      );
      await tester.pumpAndSettle();
      final explanation = find.textContaining(
        'o Android precisa da sua permissão',
      );
      expect(explanation.hitTestable(), findsOneWidget);
      expect(id('openBrowser'), findsNothing);
      expect(id('later'), findsOneWidget);

      await tester.tap(find.text('Permitir e Atualizar'));
      await tester.pump();
      expect(service.runs, hasLength(2));
      expect(explanation, findsNothing);

      // Outra falha volta ao caminho do navegador.
      service.runs.last.result.completeError(
        const UpdateInstallException('Falha ao baixar a atualização'),
      );
      await tester.pumpAndSettle();
      expect(explanation, findsNothing);
      expect(id('openBrowser'), findsOneWidget);
    });

    testWidgets('sem hash válido, oferece só o navegador', (tester) async {
      final service = _FakeUpdateService(installable: false);
      await open(tester, service);

      expect(id('download'), findsNothing);
      await tester.tap(id('openBrowser'));
      await tester.pumpAndSettle();

      expect(service.openedUrls, ['https://example.com/App.apk']);
      expect(service.runs, isEmpty);
    });

    testWidgets('no Windows, fechar continua travado e não cancela', (
      tester,
    ) async {
      final service = _FakeUpdateService(cancellable: false);
      await open(tester, service);
      await startInstall(tester);

      for (final name in ['later', 'close']) {
        await tester.tap(id(name), warnIfMissed: false);
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(UpdateDialog), findsOneWidget, reason: name);
      }
      await tester.tapAt(const Offset(5, 5));
      await tester.pump(const Duration(seconds: 1));
      expect(service.runs.single.cancellation.isCancelled, isFalse);
    });

    // 1.25 é o maior tamanho do app (WsFontScale), que ignora a escala do sistema.
    for (final scale in [1.0, 1.25, 1.5]) {
      testWidgets('cabe em 360 px com fonte ${scale}x, acima da barra do '
          'Android', (tester) async {
        const size = Size(360, 740);
        const navigationBar = 48.0;
        final service = _FakeUpdateService();
        await open(
          tester,
          service,
          size: size,
          textScale: scale,
          navigationBar: navigationBar,
        );

        void expectFits(String primary) {
          expect(tester.takeException(), isNull, reason: primary);
          for (final name in ['later', primary]) {
            final rect = tester.getRect(id(name));
            expect(
              rect.bottom,
              lessThanOrEqualTo(size.height - navigationBar),
              reason: name,
            );
            expect(rect.right, lessThanOrEqualTo(size.width), reason: name);
          }
        }

        expectFits('download');

        await startInstall(tester);
        service.runs.single
          ..onStageChange(UpdateInstallStage.downloading)
          ..onProgress(0.42);
        await tester.pump();
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expectFits('download');

        service.runs.single.result.completeError(
          const UpdatePermissionDeniedException(),
        );
        await tester.pumpAndSettle();
        expectFits('download');

        await startInstall(tester);
        service.runs.last.result.completeError(
          const UpdateInstallException(
            'O arquivo baixado falhou na verificação de integridade',
          ),
        );
        await tester.pumpAndSettle();
        expectFits('openBrowser');
      });
    }
  });
}

/// Uma chamada de [UpdateService.downloadAndInstall], controlada pelo teste.
class _InstallRun {
  _InstallRun(this.onProgress, this.onStageChange, this.cancellation);

  final void Function(double? progress) onProgress;
  final void Function(UpdateInstallStage stage) onStageChange;
  final UpdateInstallCancellation cancellation;
  final Completer<void> result = Completer<void>();
}

class _FakeUpdateService extends Fake implements UpdateService {
  _FakeUpdateService({this.installable = true, this.cancellable = true});

  final bool installable;
  final bool cancellable;
  final List<_InstallRun> runs = [];
  final List<String> openedUrls = [];

  @override
  bool canInstall(UpdateInfo info) => installable;

  @override
  bool get canCancelInstall => cancellable;

  @override
  Future<void> downloadAndInstall(
    UpdateInfo updateInfo, {
    void Function(double? progress)? onProgress,
    void Function(UpdateInstallStage stage)? onStageChange,
    UpdateInstallCancellation? cancellation,
  }) {
    final run = _InstallRun(onProgress!, onStageChange!, cancellation!);
    runs.add(run);
    return run.result.future;
  }

  @override
  Future<void> openDownloadUrl(String url) async => openedUrls.add(url);
}
