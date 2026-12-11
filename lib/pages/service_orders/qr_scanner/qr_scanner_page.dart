import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/camera_permission_gate.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/os_qr_payload.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/qr_camera.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_dialog.dart';
import 'package:go_router/go_router.dart';

/// Como o leitor foi fechado, para a lista reagir.
enum QrScannerResult {
  /// "Buscar manualmente": a lista foca a busca.
  manualSearch,
}

/// O leitor de QR só existe no app Android (a F2 não publica iOS: falta
/// `NSCameraUsageDescription`).
bool get isQrScannerSupported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

const _scannerBackground = WsColors.textPrimary;
const _onScanner = WsColors.surface;
const _invalidQrMessage = 'QR não é de uma OS do Workshop';

/// Tempo que o aviso de QR inválido fica na tela sem nova leitura inválida.
const invalidQrMessageDuration = Duration(seconds: 3);

enum _PermissionView { checking, granted, denied, permanentlyDenied }

/// Leitor do QR da OS (`workshop://os/{id}`), aberto pela lista de Ordens no
/// celular. Uma leitura válida troca o leitor pelo detalhe da OS na seção
/// Fotos; voltar do detalhe leva à lista.
class QrScannerPage extends StatefulWidget {
  static const String route = 'service_order_qr_scanner';

  const QrScannerPage({
    super.key,
    required this.cameraFactory,
    required this.permissionGate,
  });

  final QrCameraFactory cameraFactory;
  final CameraPermissionGate permissionGate;

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  late final AppLifecycleListener _lifecycle;
  _PermissionView _view = _PermissionView.checking;
  QrCamera? _camera;
  bool _invalidQr = false;
  Timer? _invalidQrTimer;

  /// Uma leitura válida já foi tratada: ignora as próximas (o scanner emite o
  /// mesmo código várias vezes por segundo).
  bool _opened = false;

  /// Diálogo "Digitar número" aberto: leituras ficam em pausa.
  bool _dialogOpen = false;

  /// Pedido de permissão em curso: o diálogo do sistema pausa e retoma o app.
  bool _requesting = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: _onAppInactive,
      onResume: _onAppResume,
    );
    unawaited(_checkPermission(requestIfDenied: true));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _invalidQrTimer?.cancel();
    final camera = _camera;
    _camera = null;
    if (camera != null) unawaited(camera.dispose());
    super.dispose();
  }

  Future<void> _checkPermission({required bool requestIfDenied}) async {
    var status = await widget.permissionGate.check();
    if (status == CameraPermissionStatus.denied && requestIfDenied) {
      status = await _request();
    }
    if (!mounted) return;
    _apply(status);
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
    if (!mounted) return;
    _apply(status);
  }

  void _apply(CameraPermissionStatus status) {
    setState(() {
      _view = switch (status) {
        CameraPermissionStatus.granted => _PermissionView.granted,
        CameraPermissionStatus.denied => _PermissionView.denied,
        CameraPermissionStatus.permanentlyDenied =>
          _PermissionView.permanentlyDenied,
      };
      if (_view == _PermissionView.granted) {
        _camera ??= widget.cameraFactory();
      }
    });
  }

  /// Liga ou desliga a câmera sem deixar erro de plataforma sem tratamento.
  static void _run(Future<void> Function() action) {
    unawaited(
      action().catchError((Object _) {
        // A prévia mostra a falha da câmera; aqui só não derruba o app.
      }),
    );
  }

  void _onAppInactive() {
    if (_requesting) return;
    final camera = _camera;
    if (camera != null) _run(camera.stop);
  }

  void _onAppResume() {
    if (_requesting || _opened) return;
    final camera = _camera;
    if (camera != null) {
      _run(camera.start);
      return;
    }
    // Volta das configurações do sistema: a permissão pode ter sido liberada.
    unawaited(_checkPermission(requestIfDenied: false));
  }

  void _onCode(String raw) {
    if (_opened || _dialogOpen) return;
    final orderId = OsQrPayload.parse(raw);
    if (orderId == null) {
      _invalidQrTimer?.cancel();
      _invalidQrTimer = Timer(invalidQrMessageDuration, _clearInvalidQr);
      if (!_invalidQr) setState(() => _invalidQr = true);
      return;
    }
    _clearInvalidQr();
    _openOrder(orderId);
  }

  void _clearInvalidQr() {
    _invalidQrTimer?.cancel();
    _invalidQrTimer = null;
    if (mounted && _invalidQr) setState(() => _invalidQr = false);
  }

  void _openOrder(int orderId) {
    if (_opened) return;
    _opened = true;
    final camera = _camera;
    if (camera != null) _run(camera.stop);
    unawaited(
      WsNavigator.pushServiceOrderDetails(
        context,
        orderId,
        replaced: true,
        initialSection: OrderDetailsSection.photos,
      ),
    );
  }

  Future<void> _typeOrderNumber() async {
    _dialogOpen = true;
    final orderId = await showDialog<int>(
      context: context,
      builder: (_) => const _OrderNumberDialog(),
    );
    _dialogOpen = false;
    if (!mounted || orderId == null) return;
    _openOrder(orderId);
  }

  void _searchManually() => context.pop(QrScannerResult.manualSearch);

  Future<void> _openSettings() => widget.permissionGate.openSettings();

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return Scaffold(
      backgroundColor: _scannerBackground,
      appBar: AppBar(
        backgroundColor: WsColors.surface,
        surfaceTintColor: WsColors.surface,
        foregroundColor: WsColors.textPrimary,
        leading: Semantics(
          identifier: 'qrScanner.back',
          child: const BackButton(),
        ),
        title: Text(
          'Ler QR',
          style: WsTextStyles.cardTitle.copyWith(color: WsColors.textPrimary),
        ),
      ),
      body: SafeArea(
        top: false,
        child: switch (_view) {
          _PermissionView.checking => const SizedBox.expand(),
          _PermissionView.denied ||
          _PermissionView.permanentlyDenied => _CameraDeniedView(
            canRetry: _view == _PermissionView.denied,
            onOpenSettings: _openSettings,
            onRetry: _retryPermission,
            onSearchManually: _searchManually,
          ),
          _PermissionView.granted => Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    camera!.buildPreview(onCode: _onCode),
                    const Center(child: _ScanFrame()),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 40,
                      child: _ScanHint(invalidQr: _invalidQr),
                    ),
                  ],
                ),
              ),
              _ScannerActions(
                torchOn: camera.torchOn,
                onToggleTorch: () => unawaited(camera.toggleTorch()),
                onTypeNumber: _typeOrderNumber,
                onSearchManually: _searchManually,
              ),
            ],
          ),
        },
      ),
    );
  }
}

/// Moldura de mira: quatro cantos e a linha de leitura.
class _ScanFrame extends StatelessWidget {
  const _ScanFrame();

  static const double _size = 230;
  static const double _corner = 38;
  static const double _stroke = 4;
  static const _side = BorderSide(color: _onScanner, width: _stroke);
  static const _radius = Radius.circular(WsRadius.md);

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: _size,
        child: Stack(
          children: [
            const Positioned(
              top: 0,
              left: 0,
              child: _Corner(
                border: Border(top: _side, left: _side),
                radius: BorderRadius.only(topLeft: _radius),
              ),
            ),
            const Positioned(
              top: 0,
              right: 0,
              child: _Corner(
                border: Border(top: _side, right: _side),
                radius: BorderRadius.only(topRight: _radius),
              ),
            ),
            const Positioned(
              bottom: 0,
              left: 0,
              child: _Corner(
                border: Border(bottom: _side, left: _side),
                radius: BorderRadius.only(bottomLeft: _radius),
              ),
            ),
            const Positioned(
              bottom: 0,
              right: 0,
              child: _Corner(
                border: Border(bottom: _side, right: _side),
                radius: BorderRadius.only(bottomRight: _radius),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              top: _size * 0.48,
              child: Container(
                height: 2,
                decoration: const BoxDecoration(
                  color: WsColors.primaryBorder,
                  boxShadow: [
                    BoxShadow(color: WsColors.primaryBorder, blurRadius: 10),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  const _Corner({required this.border, required this.radius});

  final Border border;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _ScanFrame._corner,
      height: _ScanFrame._corner,
      decoration: BoxDecoration(border: border, borderRadius: radius),
    );
  }
}

class _ScanHint extends StatelessWidget {
  const _ScanHint({required this.invalidQr});

  final bool invalidQr;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (invalidQr) ...[
          Semantics(
            identifier: 'qrScanner.invalidMessage',
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: WsSpacing.md,
                vertical: WsSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: WsColors.warningTint,
                border: Border.all(color: WsColors.warningBorder),
                borderRadius: BorderRadius.circular(WsRadius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: WsColors.warningText,
                  ),
                  const SizedBox(width: WsSpacing.sm),
                  Flexible(
                    child: Text(
                      _invalidQrMessage,
                      style: WsTextStyles.bodySmall.copyWith(
                        color: WsColors.warningText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: WsSpacing.md),
        ],
        Text(
          'Aponte para o QR da OS no computador.\n'
          'A OS abre direto na seção Fotos.',
          textAlign: TextAlign.center,
          style: WsTextStyles.body.copyWith(color: WsColors.light),
        ),
      ],
    );
  }
}

/// Lanterna, "Digitar número" e "Buscar manualmente", abaixo da câmera.
class _ScannerActions extends StatelessWidget {
  const _ScannerActions({
    required this.torchOn,
    required this.onToggleTorch,
    required this.onTypeNumber,
    required this.onSearchManually,
  });

  final ValueListenable<bool> torchOn;
  final VoidCallback onToggleTorch;
  final VoidCallback onTypeNumber;
  final VoidCallback onSearchManually;

  static final Color _ghost = _onScanner.withValues(alpha: 0.12);

  static final ButtonStyle _ghostStyle = FilledButton.styleFrom(
    backgroundColor: _ghost,
    foregroundColor: _onScanner,
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(WsSpacing.lg),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: WsSpacing.md,
        runSpacing: WsSpacing.md,
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: torchOn,
            builder: (context, on, _) => Semantics(
              identifier: 'qrScanner.torch',
              button: true,
              toggled: on,
              child: IconButton(
                tooltip: on ? 'Desligar lanterna' : 'Ligar lanterna',
                onPressed: onToggleTorch,
                style: IconButton.styleFrom(
                  backgroundColor: _ghost,
                  foregroundColor: _onScanner,
                  fixedSize: const Size.square(44),
                ),
                icon: Icon(on ? Icons.flash_on : Icons.flash_off),
              ),
            ),
          ),
          Semantics(
            identifier: 'qrScanner.typeNumber',
            button: true,
            child: FilledButton.icon(
              style: _ghostStyle,
              onPressed: onTypeNumber,
              icon: const Icon(Icons.keyboard_outlined),
              label: const Text('Digitar número'),
            ),
          ),
          Semantics(
            identifier: 'qrScanner.searchManually',
            button: true,
            child: FilledButton.icon(
              style: _ghostStyle,
              onPressed: onSearchManually,
              icon: const Icon(Icons.search),
              label: const Text('Buscar manualmente'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sem permissão de câmera: motivo, configurações e saída para a busca.
class _CameraDeniedView extends StatelessWidget {
  const _CameraDeniedView({
    required this.canRetry,
    required this.onOpenSettings,
    required this.onRetry,
    required this.onSearchManually,
  });

  /// O sistema ainda pode perguntar de novo (negada, mas não de vez).
  final bool canRetry;
  final VoidCallback onOpenSettings;
  final VoidCallback onRetry;
  final VoidCallback onSearchManually;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Semantics(
          identifier: 'qrScanner.permissionDenied',
          container: true,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: WsColors.surface,
              borderRadius: BorderRadius.circular(WsRadius.md),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: WsColors.warningTint,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.no_photography_outlined,
                      size: 22,
                      color: WsColors.warningText,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Sem acesso à câmera',
                  textAlign: TextAlign.center,
                  style: WsTextStyles.cardTitle.copyWith(
                    color: WsColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'O app precisa da câmera para ler o QR da OS e tirar '
                  'fotos. Libere a permissão nas configurações do Android.',
                  textAlign: TextAlign.center,
                  style: WsTextStyles.body.copyWith(
                    color: WsColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: WsSpacing.md),
                Semantics(
                  identifier: 'qrScanner.openSettings',
                  button: true,
                  child: FilledButton.icon(
                    onPressed: onOpenSettings,
                    icon: const Icon(Icons.settings_outlined),
                    label: const Text('Abrir configurações'),
                  ),
                ),
                if (canRetry) ...[
                  const SizedBox(height: WsSpacing.xs),
                  Semantics(
                    identifier: 'qrScanner.retryPermission',
                    button: true,
                    child: TextButton(
                      onPressed: onRetry,
                      child: const Text('Permitir câmera'),
                    ),
                  ),
                ],
                const SizedBox(height: WsSpacing.xs),
                Semantics(
                  identifier: 'qrScanner.deniedSearchManually',
                  button: true,
                  child: TextButton(
                    onPressed: onSearchManually,
                    child: const Text('Buscar manualmente'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Digitar número": só dígitos, OS positiva. Devolve o id ou `null`.
class _OrderNumberDialog extends StatefulWidget {
  const _OrderNumberDialog();

  @override
  State<_OrderNumberDialog> createState() => _OrderNumberDialogState();
}

class _OrderNumberDialogState extends State<_OrderNumberDialog> {
  final _formKey = GlobalKey<FormState>();
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  static String? _validate(String? value) {
    if ((value ?? '').trim().isEmpty) return 'Informe o número da OS';
    if (OsQrPayload.parseOrderNumber(value) == null) {
      return 'Número de OS inválido';
    }
    return null;
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(OsQrPayload.parseOrderNumber(_input.text));
  }

  @override
  Widget build(BuildContext context) {
    return WsDialog(
      title: 'Abrir OS pelo número',
      icon: Icons.keyboard_outlined,
      semanticsPrefix: 'qrScanner.numberDialog',
      size: WsDialogSize.sm,
      body: Form(
        key: _formKey,
        child: Semantics(
          identifier: 'qrScanner.numberDialog.input',
          child: TextFormField(
            controller: _input,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.go,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
            decoration: const InputDecoration(
              labelText: 'Número da OS',
              hintText: 'Ex.: 1234',
            ),
            validator: _validate,
            onFieldSubmitted: (_) => _submit(),
          ),
        ),
      ),
      secondaryAction: WsDialogAction(
        label: 'Cancelar',
        semanticsIdentifier: 'qrScanner.numberDialog.cancel',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: WsDialogAction(
        label: 'Abrir OS',
        icon: Icons.open_in_new,
        semanticsIdentifier: 'qrScanner.numberDialog.open',
        onPressed: _submit,
      ),
    );
  }
}
