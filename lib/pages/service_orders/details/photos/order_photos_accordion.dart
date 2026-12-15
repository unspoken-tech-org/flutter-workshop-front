import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/order_photo_uploads_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/photo_upload_tile.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_section.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/photo_share.dart';
import 'package:flutter_workshop_front/utils/snackbar_util.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_viewer.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_touch_target.dart';
import 'package:provider/provider.dart';

const _prefix = 'orderDetails.photos';

/// Seção Fotos do detalhe no celular (< 800 px): acordeão recolhido por
/// padrão, com as mesmas peças do desktop ([OrderPhotosScope],
/// [OrderPhotosHeader], [OrderPhotosBody]).
///
/// - Recolhido, mostra `n/8` e uma faixa com as fotos mais novas e "Tirar
///   foto" (a lista é carregada uma vez), mas não há releitura periódica: ela
///   só roda aberto **e** visível.
/// - [initiallyExpanded] (chegada pelo QR) abre e rola até a seção.
/// - [onTakePhoto] é o encaixe da captura (WORKS-116): sem ele, os botões
///   de câmera não aparecem; [uploads] (da página, para sobreviver ao
///   recolher) põe os envios na grade e no limite `n/8`.
/// - O ícone de seleção (cabeçalho aberto, com fotos) entra no modo de
///   seleção: o toque marca as fotos (pelo `id`) e "Compartilhar (n)" manda
///   todas de uma vez. O visualizador tem Compartilhar e Excluir.
class OrderPhotosAccordion extends StatefulWidget {
  const OrderPhotosAccordion({
    super.key,
    required this.info,
    this.initiallyExpanded = false,
    this.onTakePhoto,
    this.uploads,
    this.controller,
    this.sharer,
    this.imageProvider = wsNetworkPhotoImage,
  });

  final OrderPhotosInfo info;
  final bool initiallyExpanded;

  /// Abre a captura ("Tirar foto" e o atalho da câmera no cabeçalho).
  final VoidCallback? onTakePhoto;

  /// Envios de fotos do celular (WORKS-116).
  final OrderPhotoUploadsController? uploads;

  /// Controller externo (testes).
  final OrderPhotosController? controller;

  /// Download + menu de compartilhar (testes); padrão:
  /// [PlatformPhotoSharer].
  final PhotoSharer? sharer;
  final WsPhotoImageProvider imageProvider;

  @override
  State<OrderPhotosAccordion> createState() => _OrderPhotosAccordionState();
}

class _OrderPhotosAccordionState extends State<OrderPhotosAccordion> {
  late bool _expanded = widget.initiallyExpanded;
  late final PhotoShareController _share = PhotoShareController(
    sharer: widget.sharer ?? PlatformPhotoSharer(),
  );

  /// Modo de seleção e ids marcados (a lista atual filtra os que saíram).
  bool _selecting = false;
  Set<int> _selected = const {};

  @override
  void dispose() {
    _share.dispose();
    super.dispose();
  }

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

  void _toggle() => setState(() {
    _expanded = !_expanded;
    if (!_expanded) _endSelection();
  });

  void _startSelection() => setState(() {
    _selecting = true;
    _selected = const {};
  });

  void _endSelection() {
    _selecting = false;
    _selected = const {};
  }

  void _cancelSelection() => setState(_endSelection);

  void _onSelectionChanged(
    List<ServiceOrderPhoto> photos,
    ServiceOrderPhoto photo,
    bool selected,
  ) {
    final ids = {for (final p in photos) p.id};
    setState(() {
      _selected = {..._selected.where(ids.contains), if (selected) photo.id}
        ..removeWhere((id) => !selected && id == photo.id);
    });
  }

  Future<void> _shareSelected(OrderPhotosController controller) async {
    final photos = controller.photos;
    final chosen = [
      for (final p in photos)
        if (_selected.contains(p.id)) p,
    ];
    if (chosen.isEmpty) return;
    final ok = await _share.share([
      for (final p in chosen)
        (
          photo: p,
          filename: photoShareFilename(
            orderId: controller.orderId,
            photos: photos,
            photo: p,
          ),
        ),
    ]);
    if (!mounted || ok == null) return;
    if (ok) {
      setState(_endSelection);
    } else {
      SnackBarUtil().showError(photoShareErrorText);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OrderPhotosScope(
      info: widget.info,
      controller: widget.controller,
      imageProvider: widget.imageProvider,
      pollingEnabled: _expanded,
      child: _UploadsBridge(
        uploads: widget.uploads,
        child: ChangeNotifierProvider<PhotoShareController>.value(
          value: _share,
          child: WsCard(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            semanticsIdentifier: '$_prefix.section',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AccordionHeader(
                  expanded: _expanded,
                  selecting: _selecting,
                  onToggle: _toggle,
                  onTakePhoto: widget.onTakePhoto,
                  onStartSelection: _startSelection,
                  onCancelSelection: _cancelSelection,
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  alignment: Alignment.topCenter,
                  child: _expanded
                      ? _AccordionBody(
                          onTakePhoto: widget.onTakePhoto,
                          uploads: widget.uploads,
                          selecting: _selecting,
                          selectedIds: _selected,
                          onSelectionChanged: _onSelectionChanged,
                          onShareSelected: _shareSelected,
                        )
                      : _PhotoStrip(
                          onTakePhoto: widget.onTakePhoto,
                          uploads: widget.uploads,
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

class _AccordionHeader extends StatelessWidget {
  const _AccordionHeader({
    required this.expanded,
    required this.selecting,
    required this.onToggle,
    required this.onTakePhoto,
    required this.onStartSelection,
    required this.onCancelSelection,
  });

  final bool expanded;
  final bool selecting;
  final VoidCallback onToggle;
  final VoidCallback? onTakePhoto;
  final VoidCallback onStartSelection;
  final VoidCallback onCancelSelection;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<OrderPhotosController>();
    final info = context.watch<OrderPhotosInfo>();
    final hasPhotos = expanded && controller.photos.isNotEmpty;
    return Semantics(
      identifier: '$_prefix.toggle',
      button: true,
      expanded: expanded,
      child: WsTouchTarget(
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onToggle,
          child: OrderPhotosHeader(
            compact: true,
            counterPlaceholder: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                // Um toque na faixa dos botões (o vão de 2 px entre eles, o
                // canto do ícone) não pode recolher a seção: o absorvedor fecha
                // o gesto antes do `onToggle` do cabeçalho. Os botões, mais
                // internos, ganham o toque; a seta fica fora dele e o cabeçalho
                // continua alternando por ela.
                if (_hasActions(info, hasPhotos: hasPhotos))
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: () {},
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        if (hasPhotos && selecting)
                          Semantics(
                            identifier: '$_prefix.selectCancel',
                            child: IconButton(
                              tooltip: 'Cancelar seleção',
                              onPressed: onCancelSelection,
                              style: _compactIconStyle,
                              icon: const Icon(Icons.close),
                            ),
                          )
                        else if (hasPhotos)
                          Semantics(
                            identifier: '$_prefix.select',
                            child: IconButton(
                              tooltip: 'Selecionar',
                              onPressed: onStartSelection,
                              style: _compactIconStyle,
                              icon: const Icon(Icons.checklist),
                            ),
                          ),
                        if (expanded && onTakePhoto != null && !info.isClosed)
                          _CameraShortcut(
                            onPressed: controller.isFull ? null : onTakePhoto,
                            max: controller.max,
                          ),
                      ],
                    ),
                  ),
                ExcludeSemantics(
                  child: Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: WsColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Um dos botões ao lado da seta (seleção ou câmera) está visível.
  bool _hasActions(OrderPhotosInfo info, {required bool hasPhotos}) =>
      hasPhotos || (expanded && onTakePhoto != null && !info.isClosed);
}

/// Faixa da seção recolhida: envios em andamento, fotos mais novas e, no fim,
/// "Tirar foto". O que não cabe vira "+n" na última miniatura.
class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({required this.onTakePhoto, required this.uploads});

  static const _slots = 4;

  final VoidCallback? onTakePhoto;
  final OrderPhotoUploadsController? uploads;

  @override
  Widget build(BuildContext context) {
    final uploads = this.uploads;
    if (uploads == null) return _build(context, const []);
    return ListenableBuilder(
      listenable: uploads,
      builder: (context, _) => _build(context, [
        for (final tiles in photoUploadTiles(uploads).values) ...tiles,
      ]),
    );
  }

  Widget _build(BuildContext context, List<Widget> uploadTiles) {
    final controller = context.watch<OrderPhotosController>();
    final info = context.watch<OrderPhotosInfo>();
    final imageProvider = context.read<WsPhotoImageProvider>();
    final canTake = onTakePhoto != null && !info.isClosed && !controller.isFull;
    final photos = [...controller.photos]
      ..sort((a, b) {
        final byDate = b.createdAt.compareTo(a.createdAt);
        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });
    final slots = canTake ? _slots - 1 : _slots;
    final total = uploadTiles.length + photos.length;
    if (total == 0 && !canTake) {
      return const SizedBox(width: double.infinity);
    }
    final shown = [
      ...uploadTiles,
      for (final photo in photos.take(slots))
        WsPhotoThumbnail(
          key: ValueKey(photo.id),
          photo: photo,
          semanticsIdentifier: '$_prefix.photo.${photo.id}',
          imageProvider: imageProvider,
          reloadToken: controller.imageReloadToken,
          onTap: () => unawaited(openMobileOrderPhotoViewer(context, photo)),
        ),
    ].take(slots).toList();
    final hidden = total - shown.length;

    if (shown.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: _TakePhotoTile(onPressed: onTakePhoto!, wide: true),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        spacing: WsSpacing.sm,
        children: [
          for (final (i, tile) in shown.indexed)
            Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: hidden > 0 && i == shown.length - 1
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          tile,
                          _HiddenCount(count: hidden),
                        ],
                      )
                    : tile,
              ),
            ),
          if (canTake)
            Expanded(
              child: AspectRatio(
                aspectRatio: 1,
                child: _TakePhotoTile(onPressed: onTakePhoto!),
              ),
            ),
          // Poucas fotos: as miniaturas mantêm o tamanho.
          for (var i = shown.length; i < slots; i++) const Spacer(),
        ],
      ),
    );
  }
}

class _HiddenCount extends StatelessWidget {
  const _HiddenCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: WsColors.textPrimary.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(WsRadius.sm),
        ),
        child: Center(
          child: Text(
            '+$count',
            style: WsTextStyles.titleSm.copyWith(color: WsColors.onPrimary),
          ),
        ),
      ),
    );
  }
}

/// "Tirar foto" da faixa: quadrado ao lado das miniaturas ou, sem fotos, um
/// botão de largura total.
class _TakePhotoTile extends StatelessWidget {
  const _TakePhotoTile({required this.onPressed, this.wide = false});

  final VoidCallback onPressed;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final children = [
      const Icon(Icons.add_a_photo_outlined, size: 20, color: WsColors.primary),
      Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Tirar foto',
            style: WsTextStyles.labelMd.copyWith(color: WsColors.primary),
          ),
        ),
      ),
    ];
    return Semantics(
      identifier: '$_prefix.cameraShortcut',
      button: true,
      child: Material(
        color: WsColors.primaryTint,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: wide
                ? ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 36),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 8,
                      children: children,
                    ),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 4,
                    children: children,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Botões do cabeçalho em 36 px de área visual: câmera + seleção + seta
/// cabem em 360 px (com o recuo de 20 px da página e o do card). O alvo de
/// toque é o próprio 36 px (`shrinkWrap`); forçar 48 px aqui estouraria a
/// linha nessa largura.
final _compactIconStyle = IconButton.styleFrom(
  fixedSize: const Size.square(WsTouchTarget.minSize),
  minimumSize: const Size.square(WsTouchTarget.minSize),
  visualDensity: VisualDensity.standard,
  padding: EdgeInsets.zero,
  iconSize: 20,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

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
        style: _compactIconStyle.merge(
          IconButton.styleFrom(
            side: BorderSide(
              color: enabled ? WsColors.primaryBorder : WsColors.border,
            ),
            foregroundColor: WsColors.primary,
          ),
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
  const _AccordionBody({
    required this.onTakePhoto,
    required this.uploads,
    required this.selecting,
    required this.selectedIds,
    required this.onSelectionChanged,
    required this.onShareSelected,
  });

  final VoidCallback? onTakePhoto;
  final OrderPhotoUploadsController? uploads;
  final bool selecting;
  final Set<int> selectedIds;
  final void Function(
    List<ServiceOrderPhoto> photos,
    ServiceOrderPhoto photo,
    bool selected,
  )
  onSelectionChanged;
  final Future<void> Function(OrderPhotosController controller) onShareSelected;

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
    final photos = controller.photos;
    final inSelection = selecting && photos.isNotEmpty;
    // Ids que saíram da lista (releitura, exclusão) não contam.
    final selected = {
      for (final p in photos)
        if (selectedIds.contains(p.id)) p.id,
    };
    final failed = uploads?.failedCount ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: WsSpacing.xs),
        if (inSelection)
          Text(
            'Toque nas fotos para marcar',
            style: WsTextStyles.bodySmall.copyWith(
              color: WsColors.textSecondary,
            ),
          ),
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
          selectionMode: inSelection,
          selectedIds: selected,
          onSelectionChanged: (photo, value) =>
              onSelectionChanged(photos, photo, value),
        ),
        if (inSelection)
          _SelectionBar(
            count: selected.length,
            onShare: () => unawaited(onShareSelected(controller)),
          )
        else if (showTakePhoto)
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

/// "n selecionadas" e "Compartilhar (n)" (com progresso no download).
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.count, required this.onShare});

  final int count;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final sharing = context.watch<PhotoShareController>().isSharing;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              identifier: '$_prefix.selectionCount',
              child: Text(
                count == 1 ? '1 selecionada' : '$count selecionadas',
                style: WsTextStyles.bodySmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: WsColors.textPrimary,
                ),
              ),
            ),
          ),
          Semantics(
            identifier: '$_prefix.selectionShare',
            child: FilledButton.icon(
              onPressed: count == 0 || sharing ? null : onShare,
              style: FilledButton.styleFrom(shape: const StadiumBorder()),
              icon: sharing
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: WsColors.onPrimary,
                      ),
                    )
                  : const Icon(Icons.share_outlined, size: 18),
              label: Text(
                count == 0 ? 'Compartilhar' : 'Compartilhar ($count)',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Visualizador no celular: Compartilhar (menu do sistema) e Excluir (com
/// o técnico, como no desktop). Também vale com a OS encerrada.
Future<void> openMobileOrderPhotoViewer(
  BuildContext context,
  ServiceOrderPhoto photo,
) {
  final controller = context.read<OrderPhotosController>();
  final info = context.read<OrderPhotosInfo>();
  final share = context.read<PhotoShareController>();
  final imageProvider = context.read<WsPhotoImageProvider>();
  return WsPhotoViewer.show(
    context,
    builder: (dialogContext) => ListenableBuilder(
      listenable: Listenable.merge([controller, share]),
      builder: (_, _) => WsPhotoViewer(
        photos: controller.photos,
        initialPhotoId: photo.id,
        semanticsPrefix: '$_prefix.viewer',
        imageProvider: imageProvider,
        onClose: () => Navigator.of(dialogContext).pop(),
        actions: [
          WsPhotoViewerAction(
            label: share.isSharing ? 'Preparando…' : 'Compartilhar',
            icon: Icons.share_outlined,
            semanticsIdentifier: '$_prefix.viewer.share',
            enabled: !share.isSharing,
            onPressed: (viewerContext, current) => unawaited(
              _shareFromViewer(viewerContext, controller, share, current),
            ),
          ),
          WsPhotoViewerAction(
            label: 'Excluir',
            icon: Icons.delete_outline,
            tone: WsPhotoViewerActionTone.danger,
            semanticsIdentifier: '$_prefix.viewer.delete',
            enabled: !controller.deleteCommand.running,
            // Sucesso: a foto sai da lista e o visualizador vai para a
            // vizinha (ou fecha). Falha: a foto fica, com a mensagem do
            // controller (como no desktop).
            onPressed: (viewerContext, current) => unawaited(
              confirmAndDeleteOrderPhoto(
                viewerContext,
                controller: controller,
                info: info,
                photo: current,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> _shareFromViewer(
  BuildContext viewerContext,
  OrderPhotosController controller,
  PhotoShareController share,
  ServiceOrderPhoto photo,
) async {
  final ok = await share.share([
    (
      photo: photo,
      filename: photoShareFilename(
        orderId: controller.orderId,
        photos: controller.photos,
        photo: photo,
      ),
    ),
  ]);
  if (ok == false && viewerContext.mounted) {
    WsPhotoViewer.showNotice(
      viewerContext,
      const WsPhotoViewerNotice(text: photoShareErrorText, isError: true),
    );
  }
}
