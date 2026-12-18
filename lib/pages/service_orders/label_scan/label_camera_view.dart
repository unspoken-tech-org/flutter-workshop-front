import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_compressor.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/camera_orientation.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_camera.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_image_processor.dart';
import 'package:flutter_workshop_front/pages/service_orders/label_scan/label_scan_telemetry.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/camera_permission_gate.dart';

const _background = WsColors.textPrimary;
const _onCamera = WsColors.onPrimary;

/// Proporção da moldura (largura / altura): etiqueta deitada.
const labelViewfinderAspect = 1.6;

/// Largura da coluna de controles à direita, na paisagem.
const labelCameraControlsExtent = 136.0;

/// Altura da faixa de controles embaixo, no retrato (shutter + lanterna e
/// "Preencher manualmente").
const labelCameraControlsHeight = 168.0;

/// Altura da barra de cima (fechar + dica).
const labelCameraTopBarHeight = 56.0;

/// Tempo que o indicador de foco fica na tela.
const labelFocusIndicatorDuration = Duration(milliseconds: 900);

const _captureErrorMessage = 'Não foi possível tirar a foto. Tente de novo.';

/// Retângulo da moldura numa prévia de tamanho [size], com [insets] do
/// sistema (barras de status/navegação) já descontados dos controles.
///
/// É o mesmo retângulo desenhado na tela e usado no recorte.
Rect labelViewfinderRect(Size size, EdgeInsets insets) {
  final landscape = size.width > size.height;
  final area = landscape
      ? Rect.fromLTRB(
          insets.left,
          insets.top + labelCameraTopBarHeight,
          size.width - insets.right - labelCameraControlsExtent,
          size.height - insets.bottom,
        )
      : Rect.fromLTRB(
          insets.left,
          insets.top + labelCameraTopBarHeight,
          size.width - insets.right,
          size.height - insets.bottom - labelCameraControlsHeight,
        );
  const margin = WsSpacing.xl;
  final maxWidth = math.max(1.0, area.width - 2 * margin);
  final maxHeight = math.max(1.0, area.height - 2 * margin);
  var width = maxWidth;
  var height = width / labelViewfinderAspect;
  if (height > maxHeight) {
    height = maxHeight;
    width = height * labelViewfinderAspect;
  }
  return Rect.fromCenter(center: area.center, width: width, height: height);
}

enum _View {
  checking,
  denied,
  permanentlyDenied,
  unavailable,
  ready,
  captureError,
}

/// Câmera em tela cheia da leitura de etiqueta: moldura, lanterna, toque
/// para focar e shutter que captura, recorta na moldura, comprime e devolve
/// a [LabelCapture] numa ação só (sem "Usar foto").
///
/// Só esta tela libera paisagem; ao sair por qualquer caminho o retrato
/// (`portraitUp`) é restaurado antes de devolver o resultado. Fechar ou
/// "Preencher manualmente" devolvem `null`.
class LabelCameraView extends StatefulWidget {
  const LabelCameraView({
    super.key,
    required this.cameraFactory,
    required this.permissionGate,
    required this.processor,
    required this.telemetry,
    this.orientation = const SystemCameraOrientation(),
  });

  final LabelCameraFactory cameraFactory;
  final CameraPermissionGate permissionGate;
  final LabelImageProcessor processor;
  final LabelScanTelemetry telemetry;
  final CameraOrientation orientation;

  /// Abre a câmera em tela cheia e devolve a foto processada (ou `null`).
  ///
  /// O retrato é restaurado de novo aqui, antes de o chamador voltar ao
  /// formulário, mesmo se a rota sair por outro caminho.
  static Future<LabelCapture?> open(
    BuildContext context, {
    required LabelCameraFactory cameraFactory,
    required CameraPermissionGate permissionGate,
    required LabelImageProcessor processor,
    required LabelScanTelemetry telemetry,
    CameraOrientation orientation = const SystemCameraOrientation(),
  }) async {
    try {
      return await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<LabelCapture>(
          fullscreenDialog: true,
          builder: (_) => LabelCameraView(
            cameraFactory: cameraFactory,
            permissionGate: permissionGate,
            processor: processor,
            telemetry: telemetry,
            orientation: orientation,
          ),
        ),
      );
    } finally {
      await _lockPortrait(orientation);
    }
  }

  static Future<void> _lockPortrait(CameraOrientation orientation) async {
    try {
      await orientation.lockPortrait();
    } on Object {
      // Sem trava de orientação no aparelho: o manifest mantém o retrato.
    }
  }

  @override
  State<LabelCameraView> createState() => _LabelCameraViewState();
}

class _LabelCameraViewState extends State<LabelCameraView> {
  late final AppLifecycleListener _lifecycle;
  _View _view = _View.checking;
  LabelCamera? _camera;
  String _errorMessage = _captureErrorMessage;

  /// Captura/compressão em curso: novos toques no shutter são ignorados.
  bool _capturing = false;

  /// Já saindo da tela: nenhuma outra saída nem `setState`.
  bool _exiting = false;

  /// Pedido de permissão em curso: o diálogo do sistema pausa e retoma o app.
  bool _requesting = false;

  Offset? _focusPoint;
  Timer? _focusTimer;

  /// Última medida da prévia e da moldura (para o recorte).
  Size _previewSize = Size.zero;
  Rect _viewfinder = Rect.zero;

  @override
  void initState() {
    super.initState();
    unawaited(_guard(widget.orientation.allowLandscape));
    widget.telemetry.record(LabelScanEvent.cameraOpened);
    _lifecycle = AppLifecycleListener(
      onInactive: _onAppInactive,
      onResume: _onAppResume,
    );
    unawaited(_checkPermission(requestIfDenied: true));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _focusTimer?.cancel();
    unawaited(_guard(widget.orientation.lockPortrait));
    final camera = _camera;
    _camera = null;
    if (camera != null) unawaited(_guard(camera.dispose));
    super.dispose();
  }

  /// Roda [action] sem deixar erro de plataforma sem tratamento.
  static Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on Object {
      // Falha de câmera/orientação não derruba a tela.
    }
  }

  Future<void> _checkPermission({required bool requestIfDenied}) async {
    var status = await widget.permissionGate.check();
    if (status == CameraPermissionStatus.denied && requestIfDenied) {
      status = await _request();
    }
    if (!mounted || _exiting) return;
    await _apply(status);
  }

  Future<CameraPermissionStatus> _request() async {
    _requesting = true;
    try {
      return await widget.permissionGate.request();
    } finally {
      _requesting = false;
    }
  }

  Future<void> _retryPermission() async {
    final status = await _request();
    if (!mounted || _exiting) return;
    await _apply(status);
  }

  Future<void> _apply(CameraPermissionStatus status) async {
    switch (status) {
      case CameraPermissionStatus.granted:
        await _startCamera();
      case CameraPermissionStatus.denied:
        widget.telemetry.record(LabelScanEvent.permissionDenied);
        setState(() => _view = _View.denied);
      case CameraPermissionStatus.permanentlyDenied:
        widget.telemetry.record(LabelScanEvent.permissionPermanentlyDenied);
        setState(() => _view = _View.permanentlyDenied);
    }
  }

  Future<void> _startCamera() async {
    final camera = _camera ??= widget.cameraFactory();
    try {
      await camera.start();
      if (!mounted || _exiting) return;
      setState(() => _view = _View.ready);
    } on Object catch (error) {
      if (!mounted || _exiting) return;
      widget.telemetry.record(
        LabelScanEvent.cameraUnavailable,
        code: error is LabelCameraException ? error.code : 'camera.error',
      );
      setState(() => _view = _View.unavailable);
    }
  }

  void _onAppInactive() {
    if (_requesting || _capturing) return;
    final camera = _camera;
    if (camera != null && _view == _View.ready) unawaited(_guard(camera.stop));
  }

  void _onAppResume() {
    if (_requesting || _exiting) return;
    if (_camera != null && _view == _View.ready) {
      unawaited(_startCamera());
      return;
    }
    // Volta das configurações do sistema: a permissão pode ter sido liberada.
    if (_view == _View.denied || _view == _View.permanentlyDenied) {
      unawaited(_checkPermission(requestIfDenied: false));
    }
  }

  Future<void> _toggleTorch() async {
    final camera = _camera;
    if (camera == null || _capturing) return;
    await _guard(camera.toggleTorch);
  }

  void _focusAt(Offset local) {
    final camera = _camera;
    if (camera == null || _capturing || _previewSize.isEmpty) return;
    final normalized = Offset(
      (local.dx / _previewSize.width).clamp(0.0, 1.0),
      (local.dy / _previewSize.height).clamp(0.0, 1.0),
    );
    unawaited(_guard(() => camera.setFocusPoint(normalized)));
    _focusTimer?.cancel();
    _focusTimer = Timer(labelFocusIndicatorDuration, () {
      if (mounted) setState(() => _focusPoint = null);
    });
    setState(() => _focusPoint = local);
  }

  Future<void> _shoot() async {
    final camera = _camera;
    if (camera == null || _capturing || _exiting) return;
    setState(() => _capturing = true);
    final started = DateTime.now();
    final request = (size: _previewSize, viewfinder: _viewfinder);
    try {
      final Uint8List original;
      try {
        original = await camera.capture();
      } on Object catch (error) {
        widget.telemetry.record(
          LabelScanEvent.captureFailed,
          code: error is LabelCameraException ? error.code : 'camera.error',
        );
        _showCaptureError(_captureErrorMessage);
        return;
      }
      if (!mounted || _exiting) return;
      final LabelCapture result;
      try {
        result = await widget.processor.process(
          LabelCropRequest(
            original: original,
            previewSize: request.size,
            viewfinder: request.viewfinder,
          ),
        );
      } on PhotoCompressionException catch (error) {
        widget.telemetry.record(LabelScanEvent.compressionFailed);
        _showCaptureError(error.message);
        return;
      } on Object {
        widget.telemetry.record(LabelScanEvent.compressionFailed);
        _showCaptureError(PhotoCompressor.unreadableMessage);
        return;
      }
      widget.telemetry.record(
        LabelScanEvent.captureSucceeded,
        duration: DateTime.now().difference(started),
        sizeBytes: result.bytes.length,
      );
      await _exit(result);
    } finally {
      if (mounted && !_exiting) setState(() => _capturing = false);
    }
  }

  void _showCaptureError(String message) {
    if (!mounted || _exiting) return;
    // Câmera e lanterna desligadas no erro; "Tirar outra foto" reabre.
    final camera = _camera;
    if (camera != null) unawaited(_guard(camera.stop));
    setState(() {
      _errorMessage = message;
      _view = _View.captureError;
    });
  }

  void _retake() {
    widget.telemetry.record(LabelScanEvent.retakePhoto);
    unawaited(_startCamera());
  }

  void _fillManually() {
    widget.telemetry.record(LabelScanEvent.fillManually);
    unawaited(_exit(null));
  }

  /// Única saída da tela: restaura o retrato e só então devolve [result].
  Future<void> _exit(LabelCapture? result) async {
    if (_exiting) return;
    _exiting = true;
    await _guard(widget.orientation.lockPortrait);
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  Future<void> _openSettings() =>
      _guard(() => widget.permissionGate.openSettings());

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_exit(null));
      },
      child: Scaffold(
        backgroundColor: _background,
        body: switch (_view) {
          _View.checking => const _Checking(),
          _View.ready => _buildCamera(context),
          _View.denied => _StateMessage(
            semanticsIdentifier: 'labelCamera.permissionDenied',
            icon: Icons.no_photography_outlined,
            title: 'Sem acesso à câmera',
            message: 'Permita o acesso à câmera para ler a etiqueta.',
            primaryIdentifier: 'labelCamera.retryPermission',
            primaryLabel: 'Permitir câmera',
            onPrimary: _retryPermission,
            onClose: () => _exit(null),
            onFillManually: _fillManually,
          ),
          _View.permanentlyDenied => _StateMessage(
            semanticsIdentifier: 'labelCamera.permissionDenied',
            icon: Icons.no_photography_outlined,
            title: 'Sem acesso à câmera',
            message:
                'O acesso à câmera foi bloqueado. Libere nas configurações '
                'do aparelho para ler a etiqueta.',
            primaryIdentifier: 'labelCamera.openSettings',
            primaryLabel: 'Abrir configurações',
            primaryIcon: Icons.settings_outlined,
            onPrimary: _openSettings,
            onClose: () => _exit(null),
            onFillManually: _fillManually,
          ),
          _View.unavailable => _StateMessage(
            semanticsIdentifier: 'labelCamera.unavailable',
            icon: Icons.videocam_off_outlined,
            title: 'Câmera indisponível',
            message: 'Não foi possível abrir a câmera do aparelho.',
            primaryIdentifier: 'labelCamera.retryCamera',
            primaryLabel: 'Tentar de novo',
            onPrimary: _startCamera,
            onClose: () => _exit(null),
            onFillManually: _fillManually,
          ),
          _View.captureError => _StateMessage(
            semanticsIdentifier: 'labelCamera.captureError',
            icon: Icons.error_outline,
            title: 'Foto não enviada',
            message: _errorMessage,
            primaryIdentifier: 'labelCamera.retake',
            primaryLabel: 'Tirar outra foto',
            primaryIcon: Icons.photo_camera_outlined,
            onPrimary: () async => _retake(),
            onClose: () => _exit(null),
            onFillManually: _fillManually,
          ),
        },
      ),
    );
  }

  Widget _buildCamera(BuildContext context) {
    final camera = _camera!;
    final insets = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final landscape = size.width > size.height;
        final viewfinder = labelViewfinderRect(size, insets);
        _previewSize = size;
        _viewfinder = viewfinder;
        final focus = _focusPoint;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => _focusAt(details.localPosition),
                child: Semantics(
                  identifier: 'labelCamera.preview',
                  label: 'Toque para focar',
                  child: camera.buildPreview(context),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Semantics(
                  identifier: 'labelCamera.viewfinder',
                  label: 'Moldura da etiqueta',
                  child: CustomPaint(painter: _ViewfinderPainter(viewfinder)),
                ),
              ),
            ),
            if (focus != null)
              Positioned(
                left: focus.dx - 32,
                top: focus.dy - 32,
                child: IgnorePointer(
                  child: Semantics(
                    identifier: 'labelCamera.focusIndicator',
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        border: Border.all(color: WsColors.warning, width: 2),
                        borderRadius: BorderRadius.circular(WsRadius.sm),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 0,
              left: 0,
              right: landscape ? labelCameraControlsExtent + insets.right : 0,
              child: SafeArea(
                bottom: false,
                right: !landscape,
                child: SizedBox(
                  height: labelCameraTopBarHeight,
                  child: Row(
                    children: [
                      _CloseButton(onPressed: () => _exit(null)),
                      const Expanded(child: _Hint()),
                      const SizedBox(width: WsSpacing.lg),
                    ],
                  ),
                ),
              ),
            ),
            if (landscape)
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                child: SafeArea(
                  left: false,
                  child: _Controls(
                    vertical: true,
                    torchOn: camera.torchOn,
                    capturing: _capturing,
                    onToggleTorch: _toggleTorch,
                    onShoot: _shoot,
                    onFillManually: _fillManually,
                  ),
                ),
              )
            else
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: _Controls(
                    vertical: false,
                    torchOn: camera.torchOn,
                    capturing: _capturing,
                    onToggleTorch: _toggleTorch,
                    onShoot: _shoot,
                    onFillManually: _fillManually,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Checking extends StatelessWidget {
  const _Checking();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator(color: _onCamera));
  }
}

/// Escurece fora da moldura e desenha a borda.
class _ViewfinderPainter extends CustomPainter {
  _ViewfinderPainter(this.rect);

  final Rect rect;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromRectAndRadius(
      rect,
      const Radius.circular(WsRadius.md),
    );
    final shade = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(frame);
    canvas.drawPath(
      shade,
      Paint()..color = _background.withValues(alpha: 0.55),
    );
    canvas.drawRRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = _onCamera,
    );
  }

  @override
  bool shouldRepaint(_ViewfinderPainter oldDelegate) =>
      oldDelegate.rect != rect;
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'labelCamera.close',
      button: true,
      child: IconButton(
        tooltip: 'Fechar câmera',
        onPressed: onPressed,
        color: _onCamera,
        icon: const Icon(Icons.close),
      ),
    );
  }
}

/// Dica da barra de cima; reduz a fonte em vez de transbordar.
class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'labelCamera.hint',
      container: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enquadre a etiqueta do aparelho',
              style: WsTextStyles.bodySm.copyWith(
                color: _onCamera,
                fontWeight: FontWeight.w600,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.touch_app_outlined,
                  size: 14,
                  color: _onCamera.withValues(alpha: 0.75),
                ),
                const SizedBox(width: WsSpacing.xs),
                Text(
                  'Toque na etiqueta para focar',
                  style: WsTextStyles.bodySm.copyWith(
                    color: _onCamera.withValues(alpha: 0.75),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shutter, lanterna e "Preencher manualmente": shutter em cima e ações
/// embaixo no retrato; coluna à direita na paisagem.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.vertical,
    required this.torchOn,
    required this.capturing,
    required this.onToggleTorch,
    required this.onShoot,
    required this.onFillManually,
  });

  final bool vertical;
  final ValueListenable<bool> torchOn;
  final bool capturing;
  final VoidCallback onToggleTorch;
  final VoidCallback onShoot;
  final VoidCallback onFillManually;

  @override
  Widget build(BuildContext context) {
    final torch = ValueListenableBuilder<bool>(
      valueListenable: torchOn,
      builder: (context, on, _) => _GhostAction(
        identifier: 'labelCamera.torch',
        icon: on ? Icons.flash_on : Icons.flash_off,
        label: on ? 'Lanterna ligada' : 'Lanterna',
        semanticsLabel: on ? 'Desligar lanterna' : 'Ligar lanterna',
        toggled: on,
        onPressed: capturing ? null : onToggleTorch,
      ),
    );
    final manual = _GhostAction(
      identifier: 'labelCamera.fillManually',
      icon: Icons.keyboard_outlined,
      label: 'Preencher manualmente',
      onPressed: capturing ? null : onFillManually,
    );
    final shutter = _Shutter(capturing: capturing, onPressed: onShoot);
    return Container(
      color: _background.withValues(alpha: 0.6),
      width: vertical ? labelCameraControlsExtent : null,
      height: vertical ? null : labelCameraControlsHeight,
      padding: const EdgeInsets.all(WsSpacing.sm),
      child: vertical
          ? Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [torch, shutter, manual],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                shutter,
                Row(
                  children: [
                    Expanded(child: torch),
                    const SizedBox(width: WsSpacing.sm),
                    Expanded(child: manual),
                  ],
                ),
              ],
            ),
    );
  }
}

/// Botão translúcido com ícone e rótulo curto; o rótulo encolhe em vez de
/// transbordar (fonte grande, paisagem).
class _GhostAction extends StatelessWidget {
  const _GhostAction({
    required this.identifier,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.semanticsLabel,
    this.toggled,
  });

  final String identifier;
  final IconData icon;
  final String label;
  final String? semanticsLabel;
  final bool? toggled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = enabled ? _onCamera : _onCamera.withValues(alpha: 0.4);
    return Semantics(
      identifier: identifier,
      button: true,
      enabled: enabled,
      toggled: toggled,
      label: semanticsLabel ?? label,
      excludeSemantics: true,
      child: Material(
        color: _onCamera.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(WsRadius.md),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(WsRadius.md),
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: WsSpacing.sm),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 20, color: color),
                      const SizedBox(width: WsSpacing.xs),
                      Text(
                        label,
                        style: WsTextStyles.bodySm.copyWith(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.capturing, required this.onPressed});

  final bool capturing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'labelCamera.shutter',
      button: true,
      enabled: !capturing,
      label: capturing ? 'Processando foto' : 'Capturar e ler etiqueta',
      child: GestureDetector(
        onTap: capturing ? null : onPressed,
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _onCamera, width: 4),
          ),
          padding: const EdgeInsets.all(5),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: capturing ? _onCamera.withValues(alpha: 0.4) : _onCamera,
            ),
            child: capturing
                ? const Padding(
                    padding: EdgeInsets.all(WsSpacing.md),
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: _background,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

/// Permissão negada, câmera indisponível ou erro de captura/compressão: título,
/// texto, ação principal e "Preencher manualmente", rolável para caber em
/// paisagem e com fonte grande.
class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.semanticsIdentifier,
    required this.icon,
    required this.title,
    required this.message,
    required this.primaryIdentifier,
    required this.primaryLabel,
    required this.onPrimary,
    required this.onClose,
    required this.onFillManually,
    this.primaryIcon,
  });

  final String semanticsIdentifier;
  final IconData icon;
  final String title;
  final String message;
  final String primaryIdentifier;
  final String primaryLabel;
  final IconData? primaryIcon;
  final Future<void> Function() onPrimary;
  final VoidCallback onClose;
  final VoidCallback onFillManually;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                WsSpacing.xl,
                labelCameraTopBarHeight,
                WsSpacing.xl,
                WsSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Semantics(
                  identifier: semanticsIdentifier,
                  container: true,
                  liveRegion: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(icon, size: 40, color: _onCamera),
                      const SizedBox(height: WsSpacing.md),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: WsTextStyles.titleSm.copyWith(color: _onCamera),
                      ),
                      const SizedBox(height: WsSpacing.sm),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: WsTextStyles.bodySm.copyWith(
                          color: _onCamera,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: WsSpacing.xl),
                      Semantics(
                        identifier: primaryIdentifier,
                        button: true,
                        child: FilledButton.icon(
                          onPressed: onPrimary,
                          icon: primaryIcon == null
                              ? null
                              : Icon(primaryIcon, size: 18),
                          label: Text(
                            primaryLabel,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(height: WsSpacing.sm),
                      Semantics(
                        identifier: 'labelCamera.fillManually',
                        button: true,
                        child: OutlinedButton(
                          onPressed: onFillManually,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _onCamera,
                            side: BorderSide(
                              color: _onCamera.withValues(alpha: 0.6),
                            ),
                          ),
                          child: const Text(
                            'Preencher manualmente',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(top: 0, left: 0, child: _CloseButton(onPressed: onClose)),
        ],
      ),
    );
  }
}
