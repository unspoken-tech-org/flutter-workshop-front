import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/order_photo_uploads_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_upload_tile.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_section.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_viewer.dart';
import 'package:provider/provider.dart';

const _prefix = 'orderDetails.photos';

/// Seção Fotos do detalhe no celular (< 800 px): acordeão recolhido por
/// padrão, com as mesmas peças do desktop ([OrderPhotosScope],
/// [OrderPhotosHeader], [OrderPhotosBody]).
///
/// - Recolhido, o cabeçalho mostra `n/8` (a lista é carregada uma vez), mas
///   não há releitura periódica: ela só roda aberto **e** visível.
/// - [initiallyExpanded] (chegada pelo QR) abre e rola até a seção.
/// - [onTakePhoto] e [onStartSelection] são os encaixes da captura
///   (WORKS-116) e da seleção (WORKS-117): sem eles, os botões não aparecem.
/// - [uploads] (da página, para sobreviver ao recolher) põe os envios na
///   grade e no limite `n/8`.
class OrderPhotosAccordion extends StatefulWidget {
  const OrderPhotosAccordion({
    super.key,
    required this.info,
    this.initiallyExpanded = false,
    this.onTakePhoto,
    this.onStartSelection,
    this.uploads,
    this.controller,
    this.imageProvider = wsNetworkPhotoImage,
  });

  final OrderPhotosInfo info;
  final bool initiallyExpanded;

  /// Abre a captura ("Tirar foto" e o atalho da câmera no cabeçalho).
  final VoidCallback? onTakePhoto;

  /// Entra no modo de seleção (ícone no cabeçalho aberto, com fotos).
  final VoidCallback? onStartSelection;

  /// Envios de fotos do celular (WORKS-116).
  final OrderPhotoUploadsController? uploads;

  /// Controller externo (testes).
  final OrderPhotosController? controller;
  final WsPhotoImageProvider imageProvider;

  @override
  State<OrderPhotosAccordion> createState() => _OrderPhotosAccordionState();
}

class _OrderPhotosAccordionState extends State<OrderPhotosAccordion> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  void initState() {
    super.initState();
    if (widget.initiallyExpanded) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  void _reveal() {
    if (!mounted) return;
    unawaited(
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      ),
    );
  }

  void _toggle() => setState(() => _expanded = !_expanded);

  @override
  Widget build(BuildContext context) {
    return OrderPhotosScope(
      info: widget.info,
      controller: widget.controller,
      imageProvider: widget.imageProvider,
      pollingEnabled: _expanded,
      child: _UploadsBridge(
        uploads: widget.uploads,
        child: WsCard(
          semanticsIdentifier: '$_prefix.section',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _AccordionHeader(
                expanded: _expanded,
                onToggle: _toggle,
                onTakePhoto: widget.onTakePhoto,
                onStartSelection: widget.onStartSelection,
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: _expanded
                    ? _AccordionBody(
                        onTakePhoto: widget.onTakePhoto,
                        uploads: widget.uploads,
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccordionHeader extends StatelessWidget {
  const _AccordionHeader({
    required this.expanded,
    required this.onToggle,
    required this.onTakePhoto,
    required this.onStartSelection,
  });

  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback? onTakePhoto;
  final VoidCallback? onStartSelection;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<OrderPhotosController>();
    final info = context.watch<OrderPhotosInfo>();
    final onStartSelection = this.onStartSelection;
    final showSelection =
        expanded && onStartSelection != null && controller.photos.isNotEmpty;
    return Semantics(
      identifier: '$_prefix.toggle',
      button: true,
      expanded: expanded,
      child: InkWell(
        onTap: onToggle,
        child: OrderPhotosHeader(
          counterPlaceholder: true,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showSelection)
                Semantics(
                  identifier: '$_prefix.select',
                  child: IconButton(
                    tooltip: 'Selecionar',
                    onPressed: onStartSelection,
                    icon: const Icon(Icons.checklist),
                  ),
                ),
              if (onTakePhoto != null && !info.isClosed)
                _CameraShortcut(
                  onPressed: controller.isFull ? null : onTakePhoto,
                  max: controller.max,
                ),
              ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    color: WsColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Atalho da câmera no cabeçalho: desabilitado no limite.
class _CameraShortcut extends StatelessWidget {
  const _CameraShortcut({required this.onPressed, required this.max});

  final VoidCallback? onPressed;
  final int max;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      identifier: '$_prefix.cameraShortcut',
      child: IconButton(
        tooltip: enabled ? 'Tirar foto' : '$max/$max',
        onPressed: onPressed,
        style: IconButton.styleFrom(
          side: BorderSide(
            color: enabled ? WsColors.primaryBorder : WsColors.border,
          ),
          foregroundColor: WsColors.primary,
        ),
        icon: const Icon(Icons.photo_camera_outlined, size: 20),
      ),
    );
  }
}

/// Leva os envios ao [OrderPhotosController] da seção: vagas ocupadas no
/// limite e fotos confirmadas (mostradas na hora, com releitura).
class _UploadsBridge extends StatefulWidget {
  const _UploadsBridge({required this.uploads, required this.child});

  final OrderPhotoUploadsController? uploads;
  final Widget child;

  @override
  State<_UploadsBridge> createState() => _UploadsBridgeState();
}

class _UploadsBridgeState extends State<_UploadsBridge> {
  late final OrderPhotosController _photos;
  StreamSubscription<ServiceOrderPhoto>? _subscription;

  @override
  void initState() {
    super.initState();
    _photos = context.read<OrderPhotosController>();
    _attach(widget.uploads);
  }

  @override
  void didUpdateWidget(_UploadsBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.uploads, widget.uploads)) {
      _detach(oldWidget.uploads);
      _attach(widget.uploads);
    }
  }

  void _attach(OrderPhotoUploadsController? uploads) {
    if (uploads != null) {
      uploads.addListener(_syncPending);
      _subscription = uploads.confirmed.listen(_photos.photoUploaded);
    }
    // Fora do build: o contador é lido por widgets desta mesma árvore.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncPending();
      // Com a seção na tela, o aviso de foto perdida tem quem o mostre.
      unawaited(widget.uploads?.recoverLostCapture());
    });
  }

  void _detach(OrderPhotoUploadsController? uploads) {
    uploads?.removeListener(_syncPending);
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  void _syncPending() =>
      _photos.setPendingUploads(widget.uploads?.pendingCount ?? 0);

  @override
  void dispose() {
    widget.uploads?.removeListener(_syncPending);
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _AccordionBody extends StatelessWidget {
  const _AccordionBody({required this.onTakePhoto, required this.uploads});

  final VoidCallback? onTakePhoto;
  final OrderPhotoUploadsController? uploads;

  @override
  Widget build(BuildContext context) {
    final uploads = this.uploads;
    if (uploads == null) return _build(context, null);
    return ListenableBuilder(
      listenable: uploads,
      builder: (context, _) => _build(context, uploads),
    );
  }

  Widget _build(BuildContext context, OrderPhotoUploadsController? uploads) {
    final controller = context.watch<OrderPhotosController>();
    final info = context.watch<OrderPhotosInfo>();
    final onTakePhoto = this.onTakePhoto;
    // Abaixo do erro de carregamento o botão continua (mockup).
    final showTakePhoto =
        onTakePhoto != null && !info.isClosed && !controller.isLoading;
    final full = controller.isFull;
    final failed = uploads?.failedCount ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: WsSpacing.xs),
        if (failed > 0) PhotoUploadFailedNotice(count: failed),
        OrderPhotosBody(
          extraTiles: uploads == null ? const {} : photoUploadTiles(uploads),
          columns: 3,
          showDeletions: false,
          showEmptyQr: false,
          mobileCopy: true,
          emptyHint: onTakePhoto == null
              ? null
              : 'Toque em Tirar foto para registrar a entrada do aparelho.',
          onOpenPhoto: openMobileOrderPhotoViewer,
        ),
        if (showTakePhoto)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Semantics(
              identifier: '$_prefix.takePhoto',
              child: FilledButton.icon(
                onPressed: full ? null : onTakePhoto,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(
                  full
                      ? 'Tirar foto (${controller.max}/${controller.max})'
                      : 'Tirar foto',
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Visualizador no celular. Por enquanto sem ações: Compartilhar e Excluir
/// chegam com a WORKS-117.
Future<void> openMobileOrderPhotoViewer(
  BuildContext context,
  ServiceOrderPhoto photo,
) {
  final controller = context.read<OrderPhotosController>();
  final imageProvider = context.read<WsPhotoImageProvider>();
  return WsPhotoViewer.show(
    context,
    builder: (dialogContext) => ListenableBuilder(
      listenable: controller,
      builder: (_, _) => WsPhotoViewer(
        photos: controller.photos,
        initialPhotoId: photo.id,
        semanticsPrefix: '$_prefix.viewer',
        imageProvider: imageProvider,
        onClose: () => Navigator.of(dialogContext).pop(),
      ),
    ),
  );
}
