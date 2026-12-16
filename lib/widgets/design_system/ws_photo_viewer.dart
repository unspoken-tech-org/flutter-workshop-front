import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';

/// Tom visual de uma ação do [WsPhotoViewer].
enum WsPhotoViewerActionTone { light, danger }

/// Ação do rodapé do [WsPhotoViewer] (ex.: Baixar, Excluir, Compartilhar).
///
/// [onPressed] recebe o `context` do visualizador (para
/// [WsPhotoViewer.showNotice] e diálogos por cima dele) e a foto atual.
class WsPhotoViewerAction {
  const WsPhotoViewerAction({
    required this.label,
    required this.icon,
    required this.semanticsIdentifier,
    required this.onPressed,
    this.tone = WsPhotoViewerActionTone.light,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final String semanticsIdentifier;
  final void Function(BuildContext context, ServiceOrderPhoto photo) onPressed;
  final WsPhotoViewerActionTone tone;
  final bool enabled;
}

/// Aviso temporário exibido acima das ações (ex.: "Salvo em …").
class WsPhotoViewerNotice {
  const WsPhotoViewerNotice({
    required this.text,
    this.actionLabel,
    this.onAction,
    this.isError = false,
    this.actionSemanticsIdentifier,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;
  final String? actionSemanticsIdentifier;
}

/// Visualizador de fotos em tela cheia, compartilhado entre desktop e mobile.
///
/// As ações vêm de quem chama ([actions]): o desktop passa Baixar/Excluir e
/// o mobile, Compartilhar/Excluir. A foto atual é acompanhada pelo `id`:
/// se a lista muda (releitura, exclusão) o visualizador continua na mesma
/// foto ou, se ela saiu, na vizinha; sem fotos, chama [onClose].
///
/// Setas (tela larga) e teclado (← → Esc) navegam; no mobile, deslizar.
class WsPhotoViewer extends StatefulWidget {
  const WsPhotoViewer({
    super.key,
    required this.photos,
    required this.initialPhotoId,
    required this.semanticsPrefix,
    required this.onClose,
    this.actions = const [],
    this.showArrows,
    this.imageProvider = wsNetworkPhotoImage,
  });

  /// Fotos já na ordem de exibição ([orderPhotosForDisplay]).
  final List<ServiceOrderPhoto> photos;
  final int initialPhotoId;
  final String semanticsPrefix;
  final VoidCallback onClose;
  final List<WsPhotoViewerAction> actions;

  /// Setas laterais; sem valor, só com largura de 800 ou mais.
  final bool? showArrows;
  final WsPhotoImageProvider imageProvider;

  /// Abre o visualizador em tela cheia por cima da rota atual.
  static Future<void> show(
    BuildContext context, {
    required WidgetBuilder builder,
  }) {
    return showDialog<void>(
      context: context,
      useSafeArea: false,
      barrierColor: WsColors.textPrimary,
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: WsColors.textPrimary,
        child: builder(dialogContext),
      ),
    );
  }

  /// Mostra [notice] no visualizador que contém [context].
  static void showNotice(BuildContext context, WsPhotoViewerNotice notice) {
    context.findAncestorStateOfType<_WsPhotoViewerState>()?._showNotice(notice);
  }

  @override
  State<WsPhotoViewer> createState() => _WsPhotoViewerState();
}

class _WsPhotoViewerState extends State<WsPhotoViewer> {
  static const _noticeDuration = Duration(seconds: 6);

  late PageController _pageController;
  late int _currentId;
  int _currentIndex = 0;
  WsPhotoViewerNotice? _notice;

  /// Sem fotos, [WsPhotoViewer.onClose] é chamado uma vez só.
  bool _closeRequested = false;
  Timer? _noticeTimer;
  final _focusNode = FocusNode(debugLabel: 'WsPhotoViewer');

  @override
  void initState() {
    super.initState();
    _currentId = widget.initialPhotoId;
    _currentIndex = math.max(0, _indexOf(_currentId));
    _pageController = PageController(initialPage: _currentIndex);
  }

  int _indexOf(int id) => widget.photos.indexWhere((p) => p.id == id);

  @override
  void didUpdateWidget(WsPhotoViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final photos = widget.photos;
    if (photos.isEmpty) {
      if (!_closeRequested) {
        _closeRequested = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onClose();
        });
      }
      return;
    }
    _closeRequested = false;
    var index = _indexOf(_currentId);
    if (index < 0) index = math.min(_currentIndex, photos.length - 1);
    _currentId = photos[index].id;
    if (index != _currentIndex) {
      _currentIndex = index;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.jumpToPage(index);
        }
      });
    }
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    _pageController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _showNotice(WsPhotoViewerNotice notice) {
    if (!mounted) return;
    _noticeTimer?.cancel();
    setState(() => _notice = notice);
    _noticeTimer = Timer(_noticeDuration, () {
      if (mounted) setState(() => _notice = null);
    });
  }

  void _go(int delta) {
    final target = _currentIndex + delta;
    if (target < 0 || target >= widget.photos.length) return;
    unawaited(
      _pageController.animateToPage(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      ),
    );
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
      _currentId = widget.photos[index].id;
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _go(-1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _go(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      widget.onClose();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    if (photos.isEmpty) {
      return const ColoredBox(color: WsColors.textPrimary);
    }
    final index = _currentIndex.clamp(0, photos.length - 1);
    final photo = photos[index];
    final showArrows =
        widget.showArrows ?? MediaQuery.sizeOf(context).width >= 800;
    final provider = widget.imageProvider;
    final prefix = widget.semanticsPrefix;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Material(
        color: WsColors.textPrimary,
        child: SafeArea(
          child: Column(
            children: [
              _ViewerHeader(
                title:
                    '${photo.category.label} · ${index + 1} de ${photos.length}',
                subtitle: photoCaption(photo),
                closeIdentifier: '$prefix.close',
                onClose: widget.onClose,
              ),
              Expanded(
                child: Row(
                  children: [
                    if (showArrows)
                      Padding(
                        padding: const EdgeInsets.only(left: 18),
                        child: _RoundButton(
                          icon: Icons.chevron_left,
                          tooltip: 'Foto anterior',
                          semanticsIdentifier: '$prefix.previous',
                          onPressed: index > 0 ? () => _go(-1) : null,
                        ),
                      ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: photos.length,
                        onPageChanged: _onPageChanged,
                        findChildIndexCallback: (key) {
                          final id = (key as ValueKey<int>).value;
                          final i = _indexOf(id);
                          return i < 0 ? null : i;
                        },
                        itemBuilder: (context, i) => _ViewerImage(
                          key: ValueKey<int>(photos[i].id),
                          image: provider(photos[i].url),
                        ),
                      ),
                    ),
                    if (showArrows)
                      Padding(
                        padding: const EdgeInsets.only(right: 18),
                        child: _RoundButton(
                          icon: Icons.chevron_right,
                          tooltip: 'Próxima foto',
                          semanticsIdentifier: '$prefix.next',
                          onPressed: index < photos.length - 1
                              ? () => _go(1)
                              : null,
                        ),
                      ),
                  ],
                ),
              ),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(top: WsSpacing.md),
                  child: _NoticeBar(
                    notice: _notice!,
                    semanticsIdentifier: '$prefix.notice',
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(WsSpacing.lg),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: WsSpacing.sm,
                  children: [
                    for (final action in widget.actions)
                      Builder(
                        builder: (actionContext) => _ActionButton(
                          action: action,
                          onPressed: action.enabled
                              ? () => action.onPressed(actionContext, photo)
                              : null,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewerHeader extends StatelessWidget {
  const _ViewerHeader({
    required this.title,
    required this.subtitle,
    required this.closeIdentifier,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final String closeIdentifier;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        spacing: WsSpacing.md,
        children: [
          _RoundButton(
            icon: Icons.close,
            tooltip: 'Fechar',
            semanticsIdentifier: closeIdentifier,
            onPressed: onClose,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: WsColors.onPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: WsColors.onPrimary.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewerImage extends StatelessWidget {
  const _ViewerImage({super.key, required this.image});

  final ImageProvider image;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(WsRadius.sm),
            child: Image(
              image: image,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(
                  child: CircularProgressIndicator(color: WsColors.onPrimary),
                );
              },
              errorBuilder: (_, _, _) => Icon(
                Icons.broken_image_outlined,
                size: 80,
                color: WsColors.onPrimary.withValues(alpha: 0.4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.semanticsIdentifier,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final String semanticsIdentifier;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsIdentifier,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        iconSize: 26,
        style: IconButton.styleFrom(
          fixedSize: const Size(44, 44),
          backgroundColor: WsColors.onPrimary.withValues(alpha: 0.12),
          foregroundColor: WsColors.onPrimary,
          disabledBackgroundColor: WsColors.onPrimary.withValues(alpha: 0.05),
          disabledForegroundColor: WsColors.onPrimary.withValues(alpha: 0.3),
        ),
        icon: Icon(icon),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action, required this.onPressed});

  final WsPhotoViewerAction action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final danger = action.tone == WsPhotoViewerActionTone.danger;
    final fg = danger ? WsColors.dangerBorder : WsColors.onPrimary;
    return Semantics(
      identifier: action.semanticsIdentifier,
      child: TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          shape: StadiumBorder(
            side: danger
                ? BorderSide(color: fg.withValues(alpha: 0.4))
                : BorderSide.none,
          ),
          backgroundColor: danger
              ? WsColors.danger.withValues(alpha: 0.18)
              : WsColors.onPrimary.withValues(alpha: 0.12),
          foregroundColor: fg,
          disabledForegroundColor: fg.withValues(alpha: 0.4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        icon: Icon(action.icon, size: 18),
        label: Text(action.label),
      ),
    );
  }
}

class _NoticeBar extends StatelessWidget {
  const _NoticeBar({required this.notice, required this.semanticsIdentifier});

  final WsPhotoViewerNotice notice;
  final String semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final actionLabel = notice.actionLabel;
    return Semantics(
      identifier: semanticsIdentifier,
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 720),
        margin: const EdgeInsets.symmetric(horizontal: WsSpacing.lg),
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        decoration: BoxDecoration(
          color: WsColors.dark,
          borderRadius: BorderRadius.circular(WsRadius.sm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: WsSpacing.md,
          children: [
            Icon(
              notice.isError ? Icons.error_outline : Icons.check_circle_outline,
              size: 18,
              color: notice.isError ? WsColors.dangerBorder : WsColors.success,
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  notice.text,
                  style: const TextStyle(
                    fontSize: 14,
                    color: WsColors.onPrimary,
                  ),
                ),
              ),
            ),
            if (actionLabel != null)
              Semantics(
                identifier: notice.actionSemanticsIdentifier,
                child: TextButton(
                  onPressed: notice.onAction,
                  style: TextButton.styleFrom(
                    foregroundColor: WsColors.primaryBorder,
                  ),
                  child: Text(actionLabel),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
