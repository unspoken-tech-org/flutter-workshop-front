import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/core/format/br_format.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';

import '../../core/design/ws_colors.dart';
import '../../core/design/ws_radius.dart';
import '../../core/design/ws_text_styles.dart';
import '../../core/logging/app_logger.dart';
import '../../services/update/update_service.dart';
import '../design_system/ws_dialog.dart';

const String _logTag = 'UpdateDialog';

class UpdateDialog extends StatefulWidget {
  final UpdateInfo updateInfo;
  final VoidCallback onDownload;
  final Future<void> Function({
    void Function(double? progress)? onProgress,
    void Function(UpdateInstallStage stage)? onStageChange,
  })?
  onSilentInstall;

  /// Cancela a instalação em andamento. Quando existe (Android), o diálogo pode
  /// ser fechado durante o download, e fechar cancela.
  final VoidCallback? onCancelInstall;

  const UpdateDialog({
    super.key,
    required this.updateInfo,
    required this.onDownload,
    this.onSilentInstall,
    this.onCancelInstall,
  });

  static Future<void> show(
    BuildContext context,
    UpdateInfo updateInfo,
    UpdateService updateService,
  ) {
    Future<void> openBrowser() async {
      try {
        await updateService.openDownloadUrl(updateInfo.downloadUrl);
        AppLogger.info(_logTag, 'Download URL opened in browser');
        if (context.mounted) {
          SnackBarUtil().showSuccess('Download iniciado no navegador');
        }
      } catch (e, st) {
        AppLogger.error(
          _logTag,
          'Failed to open download URL',
          error: e,
          stackTrace: st,
        );
        if (context.mounted) {
          SnackBarUtil().showError('Erro ao abrir download: $e');
        }
      }
    }

    final canSilentInstall = updateService.canInstall(updateInfo);
    UpdateInstallCancellation? cancellation;

    return _showAndLog(
      context,
      canSilentInstall: canSilentInstall,
      builder: (_) => UpdateDialog(
        updateInfo: updateInfo,
        onDownload: openBrowser,
        onSilentInstall: canSilentInstall
            ? ({onProgress, onStageChange}) => updateService.downloadAndInstall(
                updateInfo,
                onProgress: onProgress,
                onStageChange: onStageChange,
                cancellation: cancellation = UpdateInstallCancellation(),
              )
            : null,
        onCancelInstall: canSilentInstall && updateService.canCancelInstall
            ? () => cancellation?.cancel()
            : null,
      ),
    );
  }

  static Future<void> _showAndLog(
    BuildContext context, {
    required bool canSilentInstall,
    required WidgetBuilder builder,
  }) async {
    AppLogger.info(_logTag, 'Showing dialog (silentInstall=$canSilentInstall)');
    try {
      await showDialog<void>(context: context, builder: builder);
      AppLogger.info(_logTag, 'Dialog route completed');
    } catch (e, st) {
      AppLogger.error(_logTag, 'Dialog route failed', error: e, stackTrace: st);
      rethrow;
    }
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _isInstalling = false;
  double? _progress;
  UpdateInstallStage? _stage;
  String? _installError;
  bool _permissionDenied = false;

  /// Progresso ou aviso, no fim do corpo: notas longas o deixariam fora da vista.
  final GlobalKey _statusKey = GlobalKey(debugLabel: 'updateDialog.status');

  void _revealStatus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final status = _statusKey.currentContext;
      if (status == null || !status.mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          status,
          alignment: 1,
          duration: const Duration(milliseconds: 200),
        ),
      );
    });
  }

  @override
  void initState() {
    super.initState();
    AppLogger.info(
      _logTag,
      'Opened: ${widget.updateInfo.currentVersion} -> '
      '${widget.updateInfo.latestVersion} '
      'hasUpdate=${widget.updateInfo.hasUpdate} '
      'silentInstall=${widget.onSilentInstall != null}',
    );
  }

  @override
  void dispose() {
    AppLogger.info(_logTag, 'Closed (installing=$_isInstalling)');
    _cancelInstall();
    super.dispose();
  }

  void _cancelInstall() {
    if (_isInstalling) widget.onCancelInstall?.call();
  }

  String get _stageLabel => switch (_stage) {
    UpdateInstallStage.downloading =>
      _progress != null
          ? 'Baixando atualização... ${(_progress! * 100).round()}%'
          : 'Baixando atualização...',
    UpdateInstallStage.verifying => 'Verificando integridade do instalador...',
    UpdateInstallStage.launching => 'Iniciando instalador...',
    null => 'Preparando atualização...',
  };

  Future<void> _startSilentInstall() async {
    final install = widget.onSilentInstall;
    AppLogger.info(
      _logTag,
      'Button "Atualizar Agora" clicked (installing=$_isInstalling)',
    );
    if (install == null || _isInstalling) return;
    setState(() {
      _isInstalling = true;
      _progress = null;
      _stage = null;
      _installError = null;
      _permissionDenied = false;
    });
    _revealStatus();
    try {
      await install(
        onProgress: (value) {
          if (!mounted) return;
          setState(() => _progress = value);
        },
        onStageChange: (stage) {
          AppLogger.info(_logTag, 'Install stage: ${stage.name}');
          if (!mounted) return;
          setState(() => _stage = stage);
        },
      );
      // No Windows o app sai ao abrir o instalador. No Android ele continua
      // atrás do instalador, e o usuário pode cancelar lá e tentar de novo.
      if (!mounted || widget.onCancelInstall == null) return;
      setState(() => _isInstalling = false);
    } on UpdateInstallCancelledException {
      if (!mounted) return;
      setState(() => _isInstalling = false);
    } on UpdatePermissionDeniedException {
      AppLogger.warning(_logTag, 'Install permission denied; asking again');
      if (!mounted) return;
      setState(() {
        _isInstalling = false;
        _permissionDenied = true;
      });
      _revealStatus();
    } catch (e) {
      AppLogger.warning(_logTag, 'Silent install failed; showing fallback');
      if (!mounted) return;
      setState(() {
        _isInstalling = false;
        _installError =
            'Não foi possível instalar automaticamente ($e). Você pode baixar pelo navegador.';
      });
      _revealStatus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final updateInfo = widget.updateInfo;
    final canClose = !_isInstalling || widget.onCancelInstall != null;

    final dialog = WsDialog(
      title: updateInfo.hasUpdate
          ? 'Atualização Disponível'
          : 'Você está atualizado',
      subtitle: updateInfo.hasUpdate
          ? 'Uma nova versão está pronta para instalar'
          : 'Nenhuma atualização necessária no momento',
      icon: Icons.system_update,
      tone: updateInfo.hasUpdate ? WsDialogTone.primary : WsDialogTone.success,
      size: WsDialogSize.md,
      semanticsPrefix: 'updateDialog',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UpdateVersionInfoCard(updateInfo: updateInfo),
          if (updateInfo.hasUpdate) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            UpdateReleaseNotesSection(updateInfo: updateInfo),
            const SizedBox(height: 12),
            UpdatePublishDateRow(updateInfo: updateInfo),
          ],
          Column(
            key: _statusKey,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isInstalling) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(value: _progress),
                const SizedBox(height: 8),
                Text(_stageLabel, style: Theme.of(context).textTheme.bodySmall),
              ],
              if (_permissionDenied) ...[
                const SizedBox(height: 16),
                const WsDialogCallout(
                  tone: WsDialogTone.warning,
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Para atualizar por aqui, o Android precisa da sua permissão. '
                    "Toque em 'Permitir e Atualizar' e ative a opção "
                    "'Permitir desta fonte'.",
                    style: TextStyle(color: WsColors.warningText),
                  ),
                ),
              ],
              if (_installError != null) ...[
                const SizedBox(height: 16),
                WsDialogCallout(
                  tone: WsDialogTone.danger,
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _installError!,
                    style: const TextStyle(color: WsColors.dangerText),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
      secondaryAction: WsDialogAction(
        label: 'Depois',
        semanticsIdentifier: 'updateDialog.later',
        onPressed: !canClose
            ? null
            : () {
                AppLogger.info(_logTag, 'Button "Depois" clicked');
                Navigator.of(context).pop();
              },
      ),
      primaryAction: _buildPrimaryAction(updateInfo),
      onClose: () {
        AppLogger.info(_logTag, 'Close button clicked');
        Navigator.of(context).pop();
      },
    );
    // O cancelamento vem já no pop: o dispose só roda depois da animação.
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _cancelInstall();
      },
      child: dialog,
    );
  }

  WsDialogAction? _buildPrimaryAction(UpdateInfo updateInfo) {
    if (!updateInfo.hasUpdate) return null;
    if (_installError != null || widget.onSilentInstall == null) {
      return WsDialogAction(
        label: _installError != null
            ? 'Abrir no Navegador'
            : 'Baixar Atualização',
        icon: Icons.open_in_browser,
        semanticsIdentifier: 'updateDialog.openBrowser',
        onPressed: () {
          AppLogger.info(
            _logTag,
            'Button "${_installError != null ? 'Abrir no Navegador' : 'Baixar Atualização'}" clicked',
          );
          Navigator.of(context).pop();
          widget.onDownload();
        },
      );
    }
    return WsDialogAction(
      label: _permissionDenied ? 'Permitir e Atualizar' : 'Atualizar Agora',
      icon: Icons.download,
      semanticsIdentifier: 'updateDialog.download',
      // `isLoading` trava todas as ações do diálogo, inclusive fechar.
      isLoading: _isInstalling && widget.onCancelInstall == null,
      onPressed: _isInstalling ? null : _startSilentInstall,
    );
  }
}

class UpdateVersionInfoCard extends StatelessWidget {
  final UpdateInfo updateInfo;

  const UpdateVersionInfoCard({super.key, required this.updateInfo});

  @override
  Widget build(BuildContext context) {
    final bg = updateInfo.hasUpdate
        ? WsColors.primaryTint
        : WsColors.successTint;
    final border = updateInfo.hasUpdate
        ? WsColors.primaryBorder
        : WsColors.warrantyBorder;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: border),
      ),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: _VersionColumn(
              title: 'Versão Atual',
              value: updateInfo.currentVersion,
              valueColor: null,
              alignEnd: false,
            ),
          ),
          if (updateInfo.hasUpdate) ...[
            const Icon(Icons.arrow_forward, color: WsColors.primary),
            Expanded(
              child: _VersionColumn(
                title: 'Nova Versão',
                value: updateInfo.latestVersion,
                valueColor: WsColors.primary,
                alignEnd: true,
              ),
            ),
          ] else ...[
            const Icon(Icons.check_circle, color: WsColors.success, size: 32),
          ],
        ],
      ),
    );
  }
}

class _VersionColumn extends StatelessWidget {
  final String title;
  final String value;
  final Color? valueColor;
  final bool alignEnd;

  const _VersionColumn({
    required this.title,
    required this.value,
    required this.valueColor,
    required this.alignEnd,
  });

  @override
  Widget build(BuildContext context) {
    final textAlign = alignEnd ? TextAlign.end : TextAlign.start;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          title,
          textAlign: textAlign,
          style: WsTextStyles.labelMd.copyWith(color: WsColors.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign: textAlign,
          style: WsTextStyles.headlineMd.copyWith(
            color: valueColor ?? WsColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class UpdateReleaseNotesSection extends StatefulWidget {
  final UpdateInfo updateInfo;

  const UpdateReleaseNotesSection({super.key, required this.updateInfo});

  @override
  State<UpdateReleaseNotesSection> createState() =>
      _UpdateReleaseNotesSectionState();
}

class _UpdateReleaseNotesSectionState extends State<UpdateReleaseNotesSection> {
  static const int _initialVisibleCount = 3;

  final ScrollController _scrollController = ScrollController();
  bool _expanded = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.updateInfo.releaseHistory;
    final headerText = entries.length > 1
        ? 'Novidades (${entries.length} versões)'
        : 'Novidades';
    final hasMore = entries.length > _initialVisibleCount;
    final visibleEntries = (!hasMore || _expanded)
        ? entries
        : entries.take(_initialVisibleCount).toList(growable: false);
    final remaining = entries.length - _initialVisibleCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          headerText,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 280),
          child: Scrollbar(
            controller: _scrollController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _scrollController,
              child: entries.isEmpty
                  ? _FallbackReleaseNotesCard(
                      notes: widget.updateInfo.releaseNotes,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < visibleEntries.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          _ReleaseNoteEntryCard(
                            entry: visibleEntries[i],
                            isLatest: entries.length > 1 && i == 0,
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
        if (hasMore) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              identifier: 'updateDialog.toggleNotes',
              child: TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(
                  _expanded
                      ? 'Mostrar menos'
                      : remaining == 1
                      ? 'Ver mais 1 versão anterior'
                      : 'Ver mais $remaining versões anteriores',
                ),
              ),
            ),
          ),
        ],
        if (widget.updateInfo.hasTruncatedHistory) ...[
          const SizedBox(height: 8),
          const _TruncatedHistoryNotice(),
        ],
      ],
    );
  }
}

class _FallbackReleaseNotesCard extends StatelessWidget {
  final String notes;

  const _FallbackReleaseNotesCard({required this.notes});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      child: Text(notes),
    );
  }
}

class _ReleaseNoteEntryCard extends StatelessWidget {
  final ReleaseNoteEntry entry;
  final bool isLatest;

  const _ReleaseNoteEntryCard({required this.entry, required this.isLatest});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateText = BrFormat.date(entry.publishedAt);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.md),
        border: Border.all(color: WsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            // Quebra em duas linhas no celular com versão longa ou fonte maior.
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      'v${entry.version}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isLatest)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: WsColors.primaryTint,
                          borderRadius: BorderRadius.circular(WsRadius.xs),
                          border: Border.all(color: WsColors.primaryBorder),
                        ),
                        child: Text(
                          'Mais recente',
                          style: WsTextStyles.labelMd.copyWith(
                            color: WsColors.primaryDeep,
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  dateText,
                  style: WsTextStyles.bodySm.copyWith(
                    color: WsColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(entry.notes),
        ],
      ),
    );
  }
}

class _TruncatedHistoryNotice extends StatelessWidget {
  const _TruncatedHistoryNotice();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Exibindo apenas as versões mais recentes. Consulte o GitHub para o histórico completo.',
      style: WsTextStyles.bodySm.copyWith(
        color: WsColors.textSecondary,
        fontStyle: FontStyle.italic,
      ),
    );
  }
}

class UpdatePublishDateRow extends StatelessWidget {
  final UpdateInfo updateInfo;

  const UpdatePublishDateRow({super.key, required this.updateInfo});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.calendar_today,
          size: 16,
          color: WsColors.textSecondary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Publicado em ${updateInfo.publishedAt.formatDateTime()}',
            style: WsTextStyles.bodySm.copyWith(color: WsColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
