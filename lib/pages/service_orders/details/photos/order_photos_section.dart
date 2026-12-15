import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/extensions/date_time_extension.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/order_photos_controller.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/photo_dialogs.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/photo_download.dart';
import 'package:flutter_workshop_front/repositories/service_order_photo/service_order_photo_repository.dart';
import 'package:flutter_workshop_front/widgets/core/ui_message_listener.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_card.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_viewer.dart';
import 'package:flutter_workshop_front/widgets/shimmer_container.dart';
import 'package:provider/provider.dart';

const _prefix = 'orderDetails.photos';

/// Dados da OS que a seção Fotos usa.
class OrderPhotosInfo {
  const OrderPhotosInfo({
    required this.orderId,
    required this.title,
    this.closedLabel,
    this.technicians = const [],
    this.defaultTechnicianName,
    required this.technicianIdByName,
  });

  final int orderId;

  /// "OS #1234 · Televisor Samsung · UN50" (subtítulo do QR).
  final String title;

  /// "OS entregue" / "OS descartada"; `null` com a OS aberta.
  final String? closedLabel;
  final List<String> technicians;

  /// Técnico da OS, pré-selecionado na exclusão.
  final String? defaultTechnicianName;
  final int? Function(String? name) technicianIdByName;

  bool get isClosed => closedLabel != null;
}

/// Dono do [OrderPhotosController] da seção: carrega a lista, liga a
/// releitura só enquanto [child] está visível na tela e exibe as mensagens.
///
/// Provê [OrderPhotosController], [OrderPhotosInfo] e [PhotoDownloader] para
/// [OrderPhotosHeader] e [OrderPhotosBody], que o desktop monta em
/// [OrderPhotosCard] e o mobile pode montar em um acordeão.
class OrderPhotosScope extends StatefulWidget {
  const OrderPhotosScope({
    super.key,
    required this.info,
    required this.child,
    this.controller,
    this.pollingEnabled = true,
    this.downloader = const PlatformPhotoDownloader(),
    this.imageProvider = wsNetworkPhotoImage,
  });

  final OrderPhotosInfo info;
  final Widget child;

  /// Controller externo (testes); sem ele, a seção cria e descarta o seu.
  final OrderPhotosController? controller;

  /// Releitura periódica permitida (ex.: acordeão do mobile aberto). Ela só
  /// roda com isto ligado **e** a seção visível na tela.
  final bool pollingEnabled;
  final PhotoDownloader downloader;
  final WsPhotoImageProvider imageProvider;

  @override
  State<OrderPhotosScope> createState() => _OrderPhotosScopeState();
}

class _OrderPhotosScopeState extends State<OrderPhotosScope> {
  late final OrderPhotosController _controller;
  late final bool _owned;
  late final AppLifecycleListener _lifecycle;
  bool _onScreen = false;
  late bool _appActive;

  @override
  void initState() {
    super.initState();
    final state = SchedulerBinding.instance.lifecycleState;
    _appActive = state == null || state == AppLifecycleState.resumed;
    _lifecycle = AppLifecycleListener(
      onResume: () => _onAppActiveChanged(true),
      onPause: () => _onAppActiveChanged(false),
      onHide: () => _onAppActiveChanged(false),
    );
    _owned = widget.controller == null;
    _controller =
        widget.controller ??
        OrderPhotosController(
          orderId: widget.info.orderId,
          repository: context.read<ServiceOrderPhotoRepository>(),
          clock: DateTime.now,
        );
    if (_controller.list == null && !_controller.loadCommand.running) {
      unawaited(_controller.load());
    }
  }

  @override
  void didUpdateWidget(OrderPhotosScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pollingEnabled != widget.pollingEnabled) _syncPolling();
  }

  void _onVisibilityChanged(bool visible) {
    _onScreen = visible;
    _syncPolling();
  }

  void _onAppActiveChanged(bool active) {
    if (_appActive == active) return;
    _appActive = active;
    _syncPolling();
    if (active) _controller.onAppResumed();
  }

  void _syncPolling() =>
      _controller.setVisible(_onScreen && widget.pollingEnabled && _appActive);

  @override
  void dispose() {
    _lifecycle.dispose();
    if (_owned) {
      _controller.dispose();
    } else {
      _controller.setVisible(false);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<OrderPhotosController>.value(value: _controller),
        Provider<OrderPhotosInfo>.value(value: widget.info),
        Provider<PhotoDownloader>.value(value: widget.downloader),
        Provider<WsPhotoImageProvider>.value(value: widget.imageProvider),
      ],
      child: UiMessageListener(
        source: _controller,
        child: VisibilityProbe(
          onVisibilityChanged: _onVisibilityChanged,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Avisa se [child] está, ao menos em parte, dentro da área visível da
/// rolagem mais próxima e numa rota ativa (`TickerMode`). Avisa `false` ao
/// sair da árvore.
class VisibilityProbe extends StatefulWidget {
  const VisibilityProbe({
    super.key,
    required this.onVisibilityChanged,
    required this.child,
  });

  final ValueChanged<bool> onVisibilityChanged;
  final Widget child;

  @override
  State<VisibilityProbe> createState() => _VisibilityProbeState();
}

class _VisibilityProbeState extends State<VisibilityProbe> {
  ScrollPosition? _position;
  bool? _visible;
  bool _tickerEnabled = true;
  bool _checkScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    final position = Scrollable.maybeOf(context)?.position;
    if (!identical(position, _position)) {
      _position?.removeListener(_scheduleCheck);
      _position = position?..addListener(_scheduleCheck);
    }
    MediaQuery.sizeOf(context);
    _scheduleCheck();
  }

  @override
  void dispose() {
    _position?.removeListener(_scheduleCheck);
    if (_visible == true) widget.onVisibilityChanged(false);
    super.dispose();
  }

  void _scheduleCheck() {
    if (_checkScheduled) return;
    _checkScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      if (mounted) _check();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  void _check() {
    final visible = _tickerEnabled && _intersectsViewport();
    if (visible == _visible) return;
    _visible = visible;
    widget.onVisibilityChanged(visible);
  }

  bool _intersectsViewport() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    Rect viewport;
    final scrollable = Scrollable.maybeOf(context);
    final scrollBox = scrollable?.context.findRenderObject();
    if (scrollBox is RenderBox && scrollBox.attached && scrollBox.hasSize) {
      viewport = scrollBox.localToGlobal(Offset.zero) & scrollBox.size;
    } else {
      viewport = Offset.zero & MediaQuery.sizeOf(context);
    }
    return rect.overlaps(viewport);
  }

  @override
  Widget build(BuildContext context) {
    _scheduleCheck();
    return widget.child;
  }
}

/// Card da seção Fotos no desktop (sempre aberto).
class OrderPhotosCard extends StatelessWidget {
  const OrderPhotosCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const WsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OrderPhotosHeader(trailing: OrderPhotosQrButton()),
          OrderPhotosBody(),
        ],
      ),
    );
  }
}

/// Ícone, título "Fotos" e contador `n/8`; [trailing] à direita.
///
/// O lado esquerdo (ícone, título e contador) encolhe com reticências no
/// título; a área de [trailing] fica com a largura própria, sem encolher
/// (com a escala de fonte grande os botões são o que não pode sumir).
class OrderPhotosHeader extends StatelessWidget {
  const OrderPhotosHeader({
    super.key,
    this.trailing,
    this.counterPlaceholder = false,
    this.compact = false,
  });

  final Widget? trailing;

  /// Pílula com shimmer no lugar do contador durante o primeiro carregamento
  /// (acordeão do mobile recolhido).
  final bool counterPlaceholder;

  /// Espaçamentos menores (acordeão do celular), onde a sobra é de poucos px.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<OrderPhotosController>();
    const title = Text(
      'Fotos',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: WsTextStyles.headlineMd,
    );
    final badge = controller.isLoading && counterPlaceholder
        ? const ShimmerContainer(width: 38, height: 22, borderRadius: 11)
        : controller.isLoading
        ? null
        : _Counter(
            count: controller.count,
            max: controller.max,
            full: controller.isFull,
          );
    // Título e contador: no acordeão do celular eles cedem espaço (reticências
    // no título) para os botões; no card do desktop o espaço é folgado e o
    // `trailing` (QR) é quem encolhe, como antes.
    final Widget middle = compact
        ? Expanded(
            child: Row(
              spacing: 6,
              children: [
                const Flexible(child: title),
                if (badge case final badge?) badge,
              ],
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [title, if (badge case final badge?) badge],
          );
    return Row(
      spacing: compact ? 8 : 10,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: WsColors.primaryTint,
            borderRadius: BorderRadius.circular(WsRadius.sm),
          ),
          child: const Icon(
            Icons.photo_library_outlined,
            size: 18,
            color: WsColors.primary,
          ),
        ),
        middle,
        if (!compact)
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: trailing,
            ),
          )
        else if (trailing case final trailing?)
          trailing,
      ],
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.count, required this.max, required this.full});

  final int count;
  final int max;
  final bool full;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: '$_prefix.counter',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: full ? WsColors.warningTint : WsColors.primaryTint,
          borderRadius: BorderRadius.circular(WsRadius.pill),
          border: Border.all(
            color: full ? WsColors.warningBorder : WsColors.primaryBorder,
          ),
        ),
        child: Text(
          '$count/$max',
          style: WsTextStyles.labelMd.copyWith(
            fontFamily: WsFonts.mono,
            color: full ? WsColors.warningText : WsColors.primaryDark,
          ),
        ),
      ),
    );
  }
}

/// "Tirar fotos no celular": abre o QR. Some com a OS encerrada e fica
/// desabilitado no limite.
class OrderPhotosQrButton extends StatelessWidget {
  const OrderPhotosQrButton({super.key});

  @override
  Widget build(BuildContext context) {
    final info = context.watch<OrderPhotosInfo>();
    final controller = context.watch<OrderPhotosController>();
    if (info.isClosed || controller.isLoading || controller.photos.isEmpty) {
      return const SizedBox.shrink();
    }
    final full = controller.isFull;
    return Tooltip(
      message: full
          ? '${controller.max}/${controller.max}: limite de fotos atingido'
          : 'Mostrar o QR para o app do celular',
      child: Semantics(
        identifier: '$_prefix.qr',
        child: OutlinedButton.icon(
          onPressed: full ? null : () => showOrderPhotoQr(context),
          style: OutlinedButton.styleFrom(
            shape: const StadiumBorder(),
            foregroundColor: WsColors.textPrimary,
            backgroundColor: WsColors.surface,
            disabledForegroundColor: WsColors.textMuted,
            disabledBackgroundColor: WsColors.surfaceSubtle,
            side: const BorderSide(color: WsColors.border),
            visualDensity: VisualDensity.compact,
            minimumSize: const Size(0, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            textStyle: WsTextStyles.labelMd.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          icon: const Icon(Icons.qr_code_2, size: 16, color: WsColors.primary),
          label: const Text(
            'Tirar fotos no celular',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

/// Abre o diálogo do QR da OS.
Future<void> showOrderPhotoQr(BuildContext context) {
  final info = context.read<OrderPhotosInfo>();
  final controller = context.read<OrderPhotosController>();
  return PhotoQrDialog.show(
    context,
    orderId: info.orderId,
    subtitle: info.title,
    listenable: controller,
    usage: () => '${controller.count}/${controller.max}',
  );
}

/// Corpo da seção: avisos, estados (carregando, erro, vazio), grade por
/// categoria e "Fotos excluídas".
///
/// [onOpenPhoto] troca o visualizador padrão (desktop: Baixar/Excluir).
class OrderPhotosBody extends StatelessWidget {
  const OrderPhotosBody({
    super.key,
    this.onOpenPhoto,
    this.columns,
    this.showDeletions = true,
    this.showEmptyQr = true,
    this.emptyHint,
    this.mobileCopy = false,
    this.selectionMode = false,
    this.selectedIds = const {},
    this.onSelectionChanged,
    this.extraTiles = const {},
  });

  final void Function(BuildContext context, ServiceOrderPhoto photo)?
  onOpenPhoto;
  final int? columns;

  /// "Fotos excluídas" (só no desktop).
  final bool showDeletions;

  /// QR no estado vazio (só no desktop).
  final bool showEmptyQr;

  /// Texto do estado vazio no lugar do QR, com a OS aberta (mobile).
  final String? emptyHint;

  /// Avisos de OS encerrada e de limite no texto do celular.
  final bool mobileCopy;

  /// Modo de seleção da grade (mobile): o toque marca em vez de abrir.
  final bool selectionMode;
  final Set<int> selectedIds;
  final void Function(ServiceOrderPhoto photo, bool selected)?
  onSelectionChanged;

  /// Miniaturas a mais por categoria (envios do celular), também abaixo do
  /// erro de carregamento.
  final Map<PhotoCategory, List<Widget>> extraTiles;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<OrderPhotosController>();
    final info = context.watch<OrderPhotosInfo>();
    final imageProvider = context.read<WsPhotoImageProvider>();

    if (controller.isLoading) {
      return const WsPhotoGridSkeleton();
    }
    final hasExtra = extraTiles.values.any((tiles) => tiles.isNotEmpty);
    if (controller.loadFailure != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: WsSpacing.md),
            child: _LoadError(),
          ),
          if (hasExtra)
            WsPhotoGrid(
              photos: const [],
              semanticsPrefix: _prefix,
              columns: columns,
              extraTiles: extraTiles,
            ),
        ],
      );
    }
    final photos = controller.photos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (info.isClosed)
          _Notice.info(
            mobileCopy
                ? '${info.closedLabel}: só é possível ver, compartilhar e '
                      'excluir fotos.'
                : '${info.closedLabel}: não é possível adicionar fotos. '
                      'A galeria continua disponível.',
          )
        else if (controller.isFull)
          _Notice.limit(
            max: controller.max,
            tail: mobileCopy
                ? ' — limite atingido. Exclua uma foto para tirar outra.'
                : ' — limite de fotos desta OS atingido. '
                      'Exclua uma foto para adicionar outra.',
          ),
        if (photos.isEmpty && !hasExtra)
          Padding(
            padding: const EdgeInsets.only(top: WsSpacing.md),
            child: _EmptyPhotos(
              orderId: info.orderId,
              showQr: showEmptyQr && !info.isClosed,
              hint: info.isClosed ? null : emptyHint,
            ),
          )
        else
          WsPhotoGrid(
            photos: photos,
            semanticsPrefix: _prefix,
            columns: columns,
            imageProvider: imageProvider,
            reloadToken: controller.imageReloadToken,
            selectionMode: selectionMode,
            selectedIds: selectedIds,
            onSelectionChanged: onSelectionChanged,
            extraTiles: extraTiles,
            onTap: (photo) =>
                (onOpenPhoto ?? openOrderPhotoViewer)(context, photo),
          ),
        if (showDeletions && controller.deletions.isNotEmpty)
          DeletedPhotosList(deletions: controller.deletions),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice.info(String this.text) : max = null, tail = null;

  const _Notice.limit({required int this.max, required String this.tail})
    : text = null;

  final String? text;
  final int? max;
  final String? tail;

  @override
  Widget build(BuildContext context) {
    final isLimit = max != null;
    final fg = isLimit ? WsColors.warningText : WsColors.textSecondary;
    final style = WsTextStyles.bodySmall.copyWith(fontSize: 13, color: fg);
    return Semantics(
      identifier: isLimit ? '$_prefix.limitNotice' : '$_prefix.closedNotice',
      child: Container(
        margin: const EdgeInsets.only(top: WsSpacing.md),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isLimit ? WsColors.warningTint : WsColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          border: Border.all(
            color: isLimit ? WsColors.warningBorder : WsColors.border,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.sm,
          children: [
            Icon(
              isLimit ? Icons.info_outline : Icons.lock_outline,
              size: 17,
              color: fg,
            ),
            Expanded(
              child: isLimit
                  ? Text.rich(
                      TextSpan(
                        style: style,
                        children: [
                          TextSpan(
                            text: '$max/$max',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: tail),
                        ],
                      ),
                    )
                  : Text(text!, style: style),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError();

  @override
  Widget build(BuildContext context) {
    final controller = context.read<OrderPhotosController>();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: WsColors.dangerTint,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: WsColors.dangerBorder),
      ),
      child: Row(
        spacing: WsSpacing.sm,
        children: [
          const Icon(Icons.error_outline, size: 17, color: WsColors.dangerText),
          Expanded(
            child: Text(
              'Não foi possível carregar as fotos.',
              style: WsTextStyles.bodySmall.copyWith(
                fontSize: 13,
                color: WsColors.dangerText,
              ),
            ),
          ),
          Semantics(
            identifier: '$_prefix.retry',
            child: OutlinedButton.icon(
              onPressed: () => unawaited(controller.load()),
              style: OutlinedButton.styleFrom(
                shape: const StadiumBorder(),
                foregroundColor: WsColors.dangerText,
                backgroundColor: WsColors.surface,
                side: const BorderSide(color: WsColors.dangerBorder),
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Tentar de novo'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPhotos extends StatelessWidget {
  const _EmptyPhotos({required this.orderId, required this.showQr, this.hint});

  final int orderId;
  final bool showQr;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: '$_prefix.empty',
      container: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
        decoration: BoxDecoration(
          color: WsColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(WsRadius.md),
          border: Border.all(color: WsColors.border),
        ),
        child: Column(
          spacing: WsSpacing.sm,
          children: [
            const Icon(
              Icons.photo_camera_outlined,
              size: 30,
              color: WsColors.textMuted,
            ),
            Text(
              'Nenhuma foto ainda',
              style: WsTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w700,
                color: WsColors.textPrimary,
              ),
            ),
            if (hint case final hint?)
              Text(
                hint,
                textAlign: TextAlign.center,
                style: WsTextStyles.bodySmall.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            if (showQr) ...[
              Text(
                'Escaneie o QR com o app no celular para fotografar este '
                'aparelho.',
                textAlign: TextAlign.center,
                style: WsTextStyles.bodySmall.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
              OrderPhotoQrCode(orderId: orderId, size: 120),
              OrderPhotoPayloadText(orderId: orderId),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Fotos excluídas (n)": categoria, técnico e data; recolhida por padrão.
class DeletedPhotosList extends StatefulWidget {
  const DeletedPhotosList({super.key, required this.deletions});

  final List<PhotoDeletion> deletions;

  @override
  State<DeletedPhotosList> createState() => _DeletedPhotosListState();
}

class _DeletedPhotosListState extends State<DeletedPhotosList> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final deletions = widget.deletions;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.only(top: 6),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: WsColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            identifier: '$_prefix.deletedToggle',
            button: true,
            expanded: _expanded,
            child: InkWell(
              mouseCursor: SystemMouseCursors.click,
              borderRadius: BorderRadius.circular(WsRadius.xs),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Fotos excluídas (${deletions.length})',
                        style: WsTextStyles.bodySm.copyWith(
                          color: WsColors.textSecondary,
                        ),
                      ),
                    ),
                    Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                      color: WsColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_expanded)
            for (final deletion in deletions) _DeletedRow(deletion: deletion),
        ],
      ),
    );
  }
}

class _DeletedRow extends StatelessWidget {
  const _DeletedRow({required this.deletion});

  final PhotoDeletion deletion;

  @override
  Widget build(BuildContext context) {
    final who = deletion.technician?.name;
    final when = deletion.deletedAt.toLocal().formatDateTime();
    final style = WsTextStyles.bodySmall.copyWith(
      fontSize: 13,
      color: WsColors.textSecondary,
    );
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: WsColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(WsRadius.sm),
        border: Border.all(color: WsColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.delete_outline,
              size: 15,
              color: WsColors.textMuted,
            ),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: style,
                children: [
                  TextSpan(
                    text: deletion.category.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: WsColors.textPrimary,
                    ),
                  ),
                  TextSpan(
                    text: who == null
                        ? ' · excluída · $when'
                        : ' · excluída por $who · $when',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Abre o visualizador do desktop (Baixar/Excluir) em [photo]. A lista
/// acompanha o controller: releituras e exclusões aparecem na hora.
Future<void> openOrderPhotoViewer(
  BuildContext context,
  ServiceOrderPhoto photo,
) {
  final controller = context.read<OrderPhotosController>();
  final info = context.read<OrderPhotosInfo>();
  final downloader = context.read<PhotoDownloader>();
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
        actions: [
          WsPhotoViewerAction(
            label: 'Baixar',
            icon: Icons.download,
            semanticsIdentifier: '$_prefix.viewer.download',
            onPressed: (viewerContext, current) => unawaited(
              downloadOrderPhoto(
                viewerContext,
                controller: controller,
                downloader: downloader,
                photo: current,
              ),
            ),
          ),
          WsPhotoViewerAction(
            label: 'Excluir',
            icon: Icons.delete_outline,
            tone: WsPhotoViewerActionTone.danger,
            semanticsIdentifier: '$_prefix.viewer.delete',
            enabled: !controller.deleteCommand.running,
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

/// Confirma (técnico pré-preenchido com o da OS) e exclui [photo].
Future<bool> confirmAndDeleteOrderPhoto(
  BuildContext context, {
  required OrderPhotosController controller,
  required OrderPhotosInfo info,
  required ServiceOrderPhoto photo,
}) async {
  final name = await DeletePhotoDialog.show(
    context,
    photo: photo,
    technicians: info.technicians,
    initialTechnicianName: info.defaultTechnicianName,
  );
  if (name == null) return false;
  final technicianId = info.technicianIdByName(name);
  if (technicianId == null) return false;
  return controller.deletePhoto(photo.id, technicianId: technicianId);
}

/// Baixa [photo] e avisa no visualizador onde salvou ("Abrir pasta").
Future<void> downloadOrderPhoto(
  BuildContext viewerContext, {
  required OrderPhotosController controller,
  required PhotoDownloader downloader,
  required ServiceOrderPhoto photo,
}) async {
  final sameCategory = controller.photos
      .where((p) => p.category == photo.category)
      .toList();
  final position = sameCategory.indexWhere((p) => p.id == photo.id) + 1;
  final result = await downloader.download(
    photo,
    fallbackName: photoFallbackFilename(
      orderId: controller.orderId,
      photo: photo,
      position: position < 1 ? 1 : position,
    ),
  );
  if (!viewerContext.mounted) return;
  switch (result) {
    case PhotoSaved(:final path, :final directory):
      WsPhotoViewer.showNotice(
        viewerContext,
        WsPhotoViewerNotice(
          text: 'Salvo em $path',
          actionLabel: 'Abrir pasta',
          actionSemanticsIdentifier: '$_prefix.viewer.openFolder',
          onAction: () => unawaited(downloader.openFolder(directory)),
        ),
      );
    case PhotoOpenedInBrowser():
      break;
    case PhotoDownloadFailed():
      WsPhotoViewer.showNotice(
        viewerContext,
        const WsPhotoViewerNotice(
          text: 'Não foi possível baixar a foto. Tente de novo.',
          isError: true,
        ),
      );
  }
}
