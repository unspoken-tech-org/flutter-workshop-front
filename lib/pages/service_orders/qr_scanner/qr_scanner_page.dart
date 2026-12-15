import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_field_decoration.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/route/ws_navigator.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/models/order_details_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/camera_permission_gate.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/os_qr_payload.dart';
import 'package:flutter_workshop_front/pages/service_orders/qr_scanner/qr_camera.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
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
const _onScanner = WsColors.onPrimary;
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

  /// Sheet "Digitar número" aberto: leituras ficam em pausa.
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
    final orderId = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: WsColors.surface,
      barrierColor: _scannerBackground.withValues(alpha: 0.6),
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(WsRadius.lg)),
        side: BorderSide(color: WsColors.border),
      ),
      builder: (_) => const _OrderNumberSheet(),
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
        foregroundColor: WsColors.textSecondary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 56,
        titleSpacing: 0,
        leading: Semantics(
          identifier: 'qrScanner.back',
          button: true,
          child: const BackButton(color: WsColors.textSecondary),
        ),
        title: Text(
          'Ler QR',
          style: WsTextStyles.headlineMd.copyWith(color: WsColors.textPrimary),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: WsColors.border),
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
                    Column(
                      children: [
                        const Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(top: WsSpacing.xl),
                            child: Center(child: _ScanFrame()),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            WsSpacing.xl,
                            0,
                            WsSpacing.xl,
                            40,
                          ),
                          child: _ScanHint(invalidQr: _invalidQr),
                        ),
                      ],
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
            Center(
              child: Container(
                width: 196,
                height: 2,
                decoration: BoxDecoration(
                  color: WsColors.primary,
                  borderRadius: BorderRadius.circular(WsRadius.pill),
                  boxShadow: [
                    BoxShadow(
                      color: WsColors.primary.withValues(alpha: 0.75),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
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
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: WsColors.warningTint,
                border: Border.all(color: WsColors.warning),
                borderRadius: BorderRadius.circular(WsRadius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: WsColors.warning,
                  ),
                  Flexible(
                    child: Text(
                      _invalidQrMessage,
                      style: WsTextStyles.labelMd.copyWith(
                        color: WsColors.warning,
                        fontWeight: FontWeight.w700,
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
          style: WsTextStyles.bodySm.copyWith(color: _onScanner, height: 1.6),
        ),
      ],
    );
  }
}

/// Lanterna, "Digitar número" e "Buscar manualmente", numa única linha abaixo
/// da câmera.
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

  static final Color _ghost = _onScanner.withValues(alpha: 0.15);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _scannerBackground,
      padding: const EdgeInsets.all(WsSpacing.lg),
      child: Row(
        spacing: WsSpacing.sm,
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
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(WsRadius.sm),
                  ),
                ),
                icon: Icon(on ? Icons.flash_on : Icons.flash_off, size: 20),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: _ScannerActionButton(
              semanticsIdentifier: 'qrScanner.typeNumber',
              icon: Icons.keyboard_outlined,
              label: 'Digitar número',
              onPressed: onTypeNumber,
            ),
          ),
          Expanded(
            flex: 5,
            child: _ScannerActionButton(
              semanticsIdentifier: 'qrScanner.searchManually',
              icon: Icons.search,
              label: 'Buscar manualmente',
              onPressed: onSearchManually,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerActionButton extends StatelessWidget {
  final String semanticsIdentifier;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _ScannerActionButton({
    required this.semanticsIdentifier,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsIdentifier,
      button: true,
      child: Material(
        color: WsColors.onPrimary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(WsRadius.sm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Icon(icon, size: 17, color: _onScanner),
                      Text(
                        label,
                        maxLines: 1,
                        style: WsTextStyles.labelMd.copyWith(
                          color: _onScanner,
                          fontWeight: FontWeight.w500,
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

  static final ButtonStyle _linkStyle = TextButton.styleFrom(
    foregroundColor: WsColors.primary,
    minimumSize: const Size(0, 36),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    textStyle: WsTextStyles.bodySm.copyWith(fontWeight: FontWeight.w500),
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final minHeight = constraints.maxHeight > 80
            ? constraints.maxHeight - 80
            : 0.0;
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Center(
              child: Semantics(
                identifier: 'qrScanner.permissionDenied',
                container: true,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: WsColors.surface,
                    borderRadius: BorderRadius.circular(WsRadius.lg),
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
                            size: 20,
                            color: WsColors.warning,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Sem acesso à câmera',
                        textAlign: TextAlign.center,
                        style: WsTextStyles.headlineMd.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'O app precisa da câmera para ler o QR da OS e tirar '
                        'fotos. Libere a permissão nas configurações do Android.',
                        textAlign: TextAlign.center,
                        style: WsTextStyles.bodySm.copyWith(
                          color: WsColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Semantics(
                        identifier: 'qrScanner.openSettings',
                        button: true,
                        child: FilledButton.icon(
                          onPressed: onOpenSettings,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(44),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            textStyle: WsTextStyles.bodyMd.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                            iconSize: 18,
                          ),
                          icon: const Icon(Icons.settings_outlined),
                          label: const Text('Abrir configurações'),
                        ),
                      ),
                      if (canRetry) ...[
                        const SizedBox(height: 6),
                        Semantics(
                          identifier: 'qrScanner.retryPermission',
                          button: true,
                          child: TextButton(
                            style: _linkStyle.touchSafe(context),
                            onPressed: onRetry,
                            child: const Text('Permitir câmera'),
                          ),
                        ),
                      ],
                      const SizedBox(height: 2),
                      Semantics(
                        identifier: 'qrScanner.deniedSearchManually',
                        button: true,
                        child: TextButton(
                          style: _linkStyle.touchSafe(context),
                          onPressed: onSearchManually,
                          child: const Text('Buscar manualmente'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// "Abrir OS pelo número": só dígitos, OS positiva. Devolve o id ou `null`.
class _OrderNumberSheet extends StatefulWidget {
  const _OrderNumberSheet();

  @override
  State<_OrderNumberSheet> createState() => _OrderNumberSheetState();
}

class _OrderNumberSheetState extends State<_OrderNumberSheet> {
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
    return AnimatedPadding(
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: WsColors.borderStrong,
                    borderRadius: BorderRadius.circular(WsRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                spacing: 10,
                children: [
                  const Icon(
                    Icons.keyboard_outlined,
                    size: 22,
                    color: WsColors.primary,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Abrir OS pelo número',
                        style: WsTextStyles.headlineMd.copyWith(
                          color: WsColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Número da OS',
                      style: WsTextStyles.bodySm.copyWith(
                        fontWeight: FontWeight.w500,
                        color: WsColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Semantics(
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
                        style: WsTextStyles.bodyMd.copyWith(
                          fontFamily: WsFonts.mono,
                          color: WsColors.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        decoration:
                            WsFieldDecoration.standard(
                              hintText: 'Ex.: 1234',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                            ).copyWith(
                              hintStyle: WsTextStyles.bodyMd.copyWith(
                                fontFamily: WsFonts.mono,
                                color: WsColors.textMuted,
                              ),
                              errorStyle: WsFieldDecoration.errorStyle.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        validator: _validate,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: Semantics(
                      identifier: 'qrScanner.numberDialog.cancel',
                      button: true,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          textStyle: WsTextStyles.bodyMd.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        child: const Text('Cancelar'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Semantics(
                      identifier: 'qrScanner.numberDialog.open',
                      button: true,
                      child: FilledButton.icon(
                        onPressed: _submit,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          textStyle: WsTextStyles.bodyMd.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          iconSize: 18,
                        ),
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: const Text('Abrir OS'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
