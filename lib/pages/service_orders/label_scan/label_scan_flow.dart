import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/config/app_config.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/result/result.dart';
import 'package:flutter_workshop_front/models/label_scan/label_scan_result.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/camera_orientation.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/fake_label_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_camera_view.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_image_processor.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_telemetry.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/camera_permission_gate.dart';
import 'package:flutter_workshop_front/repositories/label_scan/label_scan_repository.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';

/// Dependências da leitura de etiqueta (injetadas pelo `Provider`).
class LabelScanSetup {
  const LabelScanSetup({
    required this.repository,
    required this.cameraFactory,
    required this.permissionGate,
    required this.processor,
    this.telemetry = const LoggerLabelScanTelemetry(),
    this.fakeCamera = false,
    this.orientation = const SystemCameraOrientation(),
  });

  /// Câmera, permissão e processador reais, ou os hooks fake ligados pelos
  /// defines `WORKSHOP_FAKE_LABEL_*` fora de release.
  factory LabelScanSetup.create(
    LabelScanRepository repository,
    AppConfig config,
  ) {
    // Defesa em profundidade: o AppConfig já desliga em release.
    final useFakeCamera = !kReleaseMode && config.fakeLabelCamera;
    final useFakeProcessor = !kReleaseMode && config.fakeLabelProcessor;
    final useFakePermission = !kReleaseMode && config.fakeCameraPermission;
    return LabelScanSetup(
      repository: repository,
      cameraFactory: useFakeCamera
          ? () => FakeLabelCamera(fixture: config.fakeLabelFixture)
          : PluginLabelCamera.new,
      permissionGate: useFakePermission
          ? const GrantedCameraPermissionGate()
          : const PermissionHandlerCameraGate(),
      processor: useFakeProcessor
          ? const FakeLabelImageProcessor()
          : LabelImageProcessor.device,
      fakeCamera: useFakeCamera,
    );
  }

  final LabelScanRepository repository;
  final LabelCameraFactory cameraFactory;
  final CameraPermissionGate permissionGate;
  final LabelImageProcessor processor;
  final LabelScanTelemetry telemetry;

  final CameraOrientation orientation;

  /// Hook de E2E ativo: o botão aparece em qualquer plataforma.
  final bool fakeCamera;

  /// "Escanear etiqueta" só no Android (ou com a câmera fake de E2E).
  bool get buttonVisible =>
      fakeCamera ||
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);
}

/// Resultado do fluxo para o formulário da Nova OS.
sealed class LabelScanOutcome {
  const LabelScanOutcome();
}

/// Preencher o formulário com a leitura (inclui "Não é este"/"Nenhum").
final class LabelScanFill extends LabelScanOutcome {
  const LabelScanFill(this.result);
  final LabelScanResult result;
}

/// `SERIAL` confirmado: usar o aparelho existente levando o `labelScanId`.
final class LabelScanUseExisting extends LabelScanOutcome {
  const LabelScanUseExisting(this.customerDeviceId, this.labelScanId);
  final int customerDeviceId;
  final String labelScanId;
}

/// `MODEL_WITHOUT_SERIAL`: PATCH já consumiu a leitura e selecionou o aparelho.
final class LabelScanPatchedExisting extends LabelScanOutcome {
  const LabelScanPatchedExisting(this.customerDeviceId);
  final int customerDeviceId;
}

/// Erro/qualidade/vazio seguido de "Preencher manualmente": descarta campos,
/// sugestão e `labelScanId` da leitura, mantendo o que já foi digitado.
final class LabelScanDiscarded extends LabelScanOutcome {
  const LabelScanDiscarded();
}

/// PATCH do candidato `MODEL_WITHOUT_SERIAL`; `true` em sucesso.
typedef LabelScanAttach =
    Future<bool> Function(LabelScanCandidate candidate, LabelScanResult result);

/// Orquestra câmera → envio → diálogos. Os bytes da foto ficam só nesta
/// execução e são zerados ao final (inclusive após o envio opt-in).
class LabelScanFlow {
  LabelScanFlow(this.setup);

  final LabelScanSetup setup;

  LabelScanTelemetry get _telemetry => setup.telemetry;

  /// Devolve `null` quando o usuário fechou a câmera sem foto.
  Future<LabelScanOutcome?> run(
    BuildContext context, {
    required int customerId,
    required LabelScanAttach attach,
  }) async {
    final pendingSamples = <Future<void>>[];
    LabelCapture? capture;
    // "Tentar de novo" (rede/503/genérico) reenvia a mesma captura, sem
    // reabrir a câmera nem zerar os bytes.
    var resend = false;
    try {
      while (true) {
        if (!resend) {
          _discard(capture, pendingSamples);
          capture = null;
          if (!context.mounted) return null;
          capture = await LabelCameraView.open(
            context,
            cameraFactory: setup.cameraFactory,
            permissionGate: setup.permissionGate,
            processor: setup.processor,
            telemetry: _telemetry,
            orientation: setup.orientation,
          );
        }
        resend = false;
        if (capture == null || !context.mounted) return null;

        final sent = await _send(context, customerId, capture);
        if (!context.mounted) return null;
        switch (sent) {
          case Err(:final failure):
            final error = LabelScanError.from(failure);
            _telemetry.record(LabelScanEvent.networkError, code: error.code);
            final action = await _showDialog<_Next>(
              context,
              (_) => LabelScanErrorDialog(error: error),
            );
            if (action == _Next.retake) {
              if (error.kind == LabelScanErrorKind.invalidPhoto) {
                _telemetry.record(LabelScanEvent.retakePhoto);
              } else {
                _telemetry.record(LabelScanEvent.sendRetried, code: error.code);
                resend = true;
              }
              continue;
            }
            _telemetry.record(LabelScanEvent.fillManually);
            return const LabelScanDiscarded();
          case Ok(value: final result):
            if (result.isUnusable) {
              _telemetry.record(
                result.qualityIssue != null
                    ? LabelScanEvent.resultQualityIssue
                    : LabelScanEvent.resultEmpty,
                scanId: result.scanId,
                code: result.qualityIssue?.apiValue,
              );
              final bytes = capture;
              final action = await _showDialog<_Next>(
                context,
                (_) => LabelScanUnreadableDialog(
                  result: result,
                  onSaveSample: () {
                    final future = _saveSample(result.scanId, bytes);
                    pendingSamples.add(future.then((_) {}));
                    return future;
                  },
                  onDeclineSample: () => _telemetry.record(
                    LabelScanEvent.sampleDeclined,
                    scanId: result.scanId,
                  ),
                ),
              );
              if (action == _Next.retake) {
                _telemetry.record(LabelScanEvent.retakePhoto);
                continue;
              }
              _telemetry.record(LabelScanEvent.fillManually);
              return const LabelScanDiscarded();
            }
            _telemetry.record(
              LabelScanEvent.resultSuccess,
              scanId: result.scanId,
              code: result.existingDevice.match.apiValue,
            );
            return await _resolveExisting(context, result, attach);
        }
      }
    } finally {
      _discard(capture, pendingSamples);
    }
  }

  /// Zera os bytes quando nenhum envio opt-in ainda os usa.
  static void _discard(LabelCapture? capture, List<Future<void>> pending) {
    if (capture == null) return;
    final bytes = capture.bytes;
    void wipe() {
      try {
        bytes.fillRange(0, bytes.length, 0);
      } on UnsupportedError {
        // Buffers de platform channel (ex.: flutter_image_compress no Android)
        // podem ser views imutáveis (UnmodifiableUint8ListView); buffers mutáveis continuam
        // zerados e os imutáveis apenas são liberados ao GC, sem quebrar o fluxo.
      }
    }

    if (pending.isEmpty) {
      wipe();
    } else {
      unawaited(Future.wait(pending).whenComplete(wipe));
      pending.clear();
    }
  }

  Future<Result<LabelScanResult>> _send(
    BuildContext context,
    int customerId,
    LabelCapture capture,
  ) async {
    final started = DateTime.now();
    _telemetry.record(
      LabelScanEvent.sendStarted,
      sizeBytes: capture.bytes.length,
    );
    final navigator = Navigator.of(context, rootNavigator: true);
    unawaited(
      showDialog<void>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: false,
        builder: (_) => const PopScope(canPop: false, child: _ReadingDialog()),
      ),
    );
    try {
      return await setup.repository.scan(
        customerId: customerId,
        bytes: capture.bytes,
        mediaType: capture.mediaType,
      );
    } finally {
      navigator.pop();
      _telemetry.record(
        LabelScanEvent.sendFinished,
        duration: DateTime.now().difference(started),
      );
    }
  }

  Future<String?> _saveSample(String scanId, LabelCapture? capture) async {
    if (capture == null) return 'Não foi possível salvar a foto para análise.';
    final result = await setup.repository.saveSample(
      scanId: scanId,
      bytes: capture.bytes,
      mediaType: capture.mediaType,
    );
    switch (result) {
      case Ok():
        _telemetry.record(LabelScanEvent.sampleSaved, scanId: scanId);
        return null;
      case Err(:final failure):
        _telemetry.record(LabelScanEvent.networkError, scanId: scanId);
        return labelSampleErrorMessage(failure);
    }
  }

  Future<LabelScanOutcome> _resolveExisting(
    BuildContext context,
    LabelScanResult result,
    LabelScanAttach attach,
  ) async {
    final existing = result.existingDevice;
    final candidates = existing.candidates;
    if (candidates.isEmpty || !context.mounted) return LabelScanFill(result);
    switch (existing.match) {
      case ExistingDeviceMatchType.serial:
        final candidate = candidates.first;
        final use = await _showDialog<bool>(
          context,
          (_) => LabelScanSerialMatchDialog(candidate: candidate),
        );
        if (use == true) {
          return LabelScanUseExisting(candidate.id, result.scanId);
        }
        return LabelScanFill(result);
      case ExistingDeviceMatchType.modelWithoutSerial:
        final chosen = await _showDialog<int>(
          context,
          (_) => LabelScanCandidatesDialog(
            candidates: candidates,
            onSelect: (candidate) => attach(candidate, result),
          ),
        );
        if (chosen != null) return LabelScanPatchedExisting(chosen);
        return LabelScanFill(result);
      case ExistingDeviceMatchType.none:
        return LabelScanFill(result);
    }
  }

  static Future<T?> _showDialog<T>(
    BuildContext context,
    WidgetBuilder builder,
  ) => showDialog<T>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    builder: builder,
  );
}

enum _Next { retake, manual }

class _ReadingDialog extends StatelessWidget {
  const _ReadingDialog();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'labelScan.reading',
      child: const Dialog(
        child: Padding(
          padding: EdgeInsets.all(WsSpacing.xl),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: WsSpacing.lg,
            children: [
              SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              Flexible(child: Text('Lendo etiqueta…')),
            ],
          ),
        ),
      ),
    );
  }
}

/// Falha do envio: "Tentar de novo"/"Tirar outra foto" (quando faz sentido)
/// e "Preencher manualmente".
class LabelScanErrorDialog extends StatelessWidget {
  const LabelScanErrorDialog({super.key, required this.error});

  final LabelScanError error;

  @override
  Widget build(BuildContext context) {
    final retryLabel = error.kind == LabelScanErrorKind.invalidPhoto
        ? 'Tirar outra foto'
        : 'Tentar de novo';
    return WsDialog(
      semanticsPrefix: 'labelScan.errorDialog',
      title: 'Não foi possível ler a etiqueta',
      icon: Icons.error_outline,
      tone: WsDialogTone.warning,
      showClose: false,
      body: Text(error.message, style: WsTextStyles.bodyMd),
      secondaryAction: WsDialogAction(
        label: 'Preencher manualmente',
        semanticsIdentifier: 'labelScan.fillManually',
        onPressed: () => Navigator.of(context).pop(_Next.manual),
      ),
      primaryAction: error.canRetry
          ? WsDialogAction(
              label: retryLabel,
              semanticsIdentifier: 'labelScan.retakePhoto',
              onPressed: () => Navigator.of(context).pop(_Next.retake),
            )
          : null,
    );
  }
}

/// `qualityIssue` ou extração vazia, com o card opt-in quando elegível.
class LabelScanUnreadableDialog extends StatefulWidget {
  const LabelScanUnreadableDialog({
    super.key,
    required this.result,
    required this.onSaveSample,
    required this.onDeclineSample,
  });

  final LabelScanResult result;

  /// Envia a amostra; devolve a mensagem de erro ou `null` em sucesso.
  final Future<String?> Function() onSaveSample;
  final VoidCallback onDeclineSample;

  @override
  State<LabelScanUnreadableDialog> createState() =>
      _LabelScanUnreadableDialogState();
}

enum _SampleState { offered, saving, saved, failed, hidden }

class _LabelScanUnreadableDialogState extends State<LabelScanUnreadableDialog> {
  late _SampleState _sample = widget.result.sampleOptInAvailable
      ? _SampleState.offered
      : _SampleState.hidden;
  String? _sampleError;

  Future<void> _save() async {
    setState(() => _sample = _SampleState.saving);
    final error = await widget.onSaveSample();
    if (!mounted) return;
    setState(() {
      _sampleError = error;
      _sample = error == null ? _SampleState.saved : _SampleState.failed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final issue = widget.result.qualityIssue;
    final message = issue == null
        ? 'Não identificamos marca, modelo, série nem tensão na foto.'
        : '${issue.message}. Tente de novo com a etiqueta inteira na '
              'moldura e bem iluminada.';
    return WsDialog(
      semanticsPrefix: 'labelScan.unreadableDialog',
      title: issue == null ? 'Não foi possível ler a etiqueta' : issue.message,
      icon: Icons.photo_camera_outlined,
      tone: WsDialogTone.warning,
      showClose: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.md,
        children: [
          Text(message, style: WsTextStyles.bodyMd),
          if (_sample != _SampleState.hidden) _optInCard(),
        ],
      ),
      secondaryAction: WsDialogAction(
        label: 'Preencher manualmente',
        semanticsIdentifier: 'labelScan.fillManually',
        onPressed: () => Navigator.of(context).pop(_Next.manual),
      ),
      primaryAction: WsDialogAction(
        label: 'Tirar outra foto',
        semanticsIdentifier: 'labelScan.retakePhoto',
        onPressed: () => Navigator.of(context).pop(_Next.retake),
      ),
    );
  }

  Widget _optInCard() {
    final Widget content = switch (_sample) {
      _SampleState.saved => Semantics(
        identifier: 'labelScan.sampleSaved',
        child: Text(
          'Foto salva para análise. Obrigado!',
          style: WsTextStyles.bodySm.copyWith(color: WsColors.successText),
        ),
      ),
      _SampleState.failed => Semantics(
        identifier: 'labelScan.sampleError',
        child: Text(
          _sampleError ?? 'Não foi possível salvar a foto para análise.',
          style: WsTextStyles.bodySm.copyWith(color: WsColors.dangerText),
        ),
      ),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.sm,
        children: [
          Text(
            'Salvar esta foto para melhorar a leitura?',
            style: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w600),
          ),
          Wrap(
            spacing: WsSpacing.sm,
            runSpacing: WsSpacing.sm,
            alignment: WrapAlignment.end,
            children: [
              Semantics(
                identifier: 'labelScan.declineSample',
                child: TextButton(
                  onPressed: _sample == _SampleState.saving
                      ? null
                      : () {
                          widget.onDeclineSample();
                          setState(() => _sample = _SampleState.hidden);
                        },
                  child: const Text('Agora não'),
                ),
              ),
              Semantics(
                identifier: 'labelScan.saveSample',
                child: OutlinedButton(
                  onPressed: _sample == _SampleState.saving ? null : _save,
                  child: _sample == _SampleState.saving
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Salvar foto'),
                ),
              ),
            ],
          ),
        ],
      ),
    };
    return Semantics(
      identifier: 'labelScan.sampleOptIn',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(WsSpacing.md),
        decoration: BoxDecoration(
          color: WsColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(WsRadius.md),
          border: Border.all(color: WsColors.border),
        ),
        child: content,
      ),
    );
  }
}

String _candidateTitle(LabelScanCandidate c) => [
  c.typeName,
  c.brandName,
  c.modelName,
].where((s) => s.trim().isNotEmpty).join(' · ');

/// `SERIAL`: "Usar este aparelho" / "Não é este".
class LabelScanSerialMatchDialog extends StatelessWidget {
  const LabelScanSerialMatchDialog({super.key, required this.candidate});

  final LabelScanCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final blocked = candidate.isBlocked;
    return WsDialog(
      semanticsPrefix: 'labelScan.serialMatchDialog',
      title: 'Etiqueta corresponde ao aparelho ${candidate.code}',
      icon: Icons.devices_other,
      onClose: () => Navigator.of(context).pop(false),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.sm,
        children: [
          Text(_candidateTitle(candidate), style: WsTextStyles.bodyMd),
          if (blocked) _CandidateBadge(candidate: candidate),
        ],
      ),
      secondaryAction: WsDialogAction(
        label: 'Não é este',
        semanticsIdentifier: 'labelScan.notThisDevice',
        onPressed: () => Navigator.of(context).pop(false),
      ),
      primaryAction: WsDialogAction(
        label: 'Usar este aparelho',
        semanticsIdentifier: 'labelScan.useExistingDevice',
        onPressed: blocked ? null : () => Navigator.of(context).pop(true),
      ),
    );
  }
}

/// `MODEL_WITHOUT_SERIAL`: escolhe um candidato (PATCH) ou "Nenhum".
/// Fecha com o id do aparelho atualizado, ou `null`.
class LabelScanCandidatesDialog extends StatefulWidget {
  const LabelScanCandidatesDialog({
    super.key,
    required this.candidates,
    required this.onSelect,
  });

  final List<LabelScanCandidate> candidates;
  final Future<bool> Function(LabelScanCandidate candidate) onSelect;

  @override
  State<LabelScanCandidatesDialog> createState() =>
      _LabelScanCandidatesDialogState();
}

class _LabelScanCandidatesDialogState extends State<LabelScanCandidatesDialog> {
  int? _saving;

  Future<void> _select(LabelScanCandidate candidate) async {
    setState(() => _saving = candidate.id);
    final ok = await widget.onSelect(candidate);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(candidate.id);
    } else {
      // Falha do PATCH mantém o diálogo para tentar de novo ou "Nenhum".
      setState(() => _saving = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _saving != null;
    return WsDialog(
      semanticsPrefix: 'labelScan.candidatesDialog',
      title: 'Já está cadastrado?',
      icon: Icons.devices_other,
      onClose: busy ? null : () => Navigator.of(context).pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: WsSpacing.sm,
        children: [
          const Text(
            'O cliente tem aparelho(s) deste modelo sem número de série.',
            style: WsTextStyles.bodySm,
          ),
          for (final c in widget.candidates)
            Semantics(
              identifier: 'labelScan.candidate.${c.id}',
              button: true,
              enabled: !c.isBlocked && !busy,
              child: Material(
                color: c.isBlocked ? WsColors.surfaceSubtle : WsColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(WsRadius.md),
                  side: const BorderSide(color: WsColors.border),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(WsRadius.md),
                  onTap: c.isBlocked || busy ? null : () => _select(c),
                  child: Padding(
                    padding: const EdgeInsets.all(WsSpacing.md),
                    child: Row(
                      spacing: WsSpacing.sm,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              Text(
                                c.code,
                                style: WsTextStyles.bodyMd.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: c.isBlocked
                                      ? WsColors.textSecondary
                                      : null,
                                ),
                              ),
                              Text(
                                [
                                  _candidateTitle(c),
                                  if (c.colors.isNotEmpty) c.colors.join(', '),
                                  if ((c.label ?? '').isNotEmpty) c.label!,
                                ].join(' · '),
                                style: WsTextStyles.bodySm,
                              ),
                              if (c.isBlocked) _CandidateBadge(candidate: c),
                            ],
                          ),
                        ),
                        if (_saving == c.id)
                          const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      primaryAction: WsDialogAction(
        label: 'Nenhum, é outro aparelho',
        semanticsIdentifier: 'labelScan.noneOfCandidates',
        onPressed: busy ? null : () => Navigator.of(context).pop(),
      ),
    );
  }
}

class _CandidateBadge extends StatelessWidget {
  const _CandidateBadge({required this.candidate});

  final LabelScanCandidate candidate;

  @override
  Widget build(BuildContext context) {
    final text = candidate.disposed
        ? 'Descartado'
        : candidate.openOrderId == null
        ? 'Na oficina'
        : 'Na oficina (OS #${candidate.openOrderId})';
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: WsColors.warningTint,
          borderRadius: BorderRadius.circular(WsRadius.sm),
        ),
        child: Text(text, style: WsTextStyles.bodySm),
      ),
    );
  }
}
