import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/widgets/shimmer_container.dart';
import 'package:intl/intl.dart';

/// Rótulo e ícone de cada categoria de foto.
extension PhotoCategoryVisuals on PhotoCategory {
  String get label => switch (this) {
    PhotoCategory.entrada => 'Entrada',
    PhotoCategory.defeito => 'Defeito',
    PhotoCategory.pronto => 'Pronto',
  };

  IconData get icon => switch (this) {
    PhotoCategory.entrada => Icons.login,
    PhotoCategory.defeito => Icons.report_problem_outlined,
    PhotoCategory.pronto => Icons.task_alt,
  };
}

/// Ordem de exibição das fotos (grade e visualizador): Entrada → Defeito →
/// Pronto e, dentro da categoria, da mais antiga para a mais nova.
List<ServiceOrderPhoto> orderPhotosForDisplay(
  Iterable<ServiceOrderPhoto> photos,
) {
  final sorted = photos.toList()
    ..sort((a, b) {
      final byCategory = a.category.index.compareTo(b.category.index);
      if (byCategory != 0) return byCategory;
      final byDate = a.createdAt.compareTo(b.createdAt);
      if (byDate != 0) return byDate;
      return a.id.compareTo(b.id);
    });
  return sorted;
}

/// Fonte da imagem a partir da URL (padrão: rede).
typedef WsPhotoImageProvider = ImageProvider Function(String url);

/// [WsPhotoImageProvider] padrão: [NetworkImage].
ImageProvider wsNetworkPhotoImage(String url) => NetworkImage(url);

/// Grade de miniaturas agrupada por categoria (Entrada → Defeito → Pronto),
/// compartilhada entre desktop e mobile.
///
/// A identidade de cada miniatura é o `id` da foto (`ValueKey` e
/// `Semantics(identifier: '<semanticsPrefix>.photo.<id>')`).
///
/// Com [selectionMode], o toque marca/desmarca a foto ([onSelectionChanged])
/// em vez de abri-la ([onTap]).
///
/// [extraTiles] entram no fim da categoria (ex.: fotos sendo enviadas).
class WsPhotoGrid extends StatelessWidget {
  const WsPhotoGrid({
    super.key,
    required this.photos,
    required this.semanticsPrefix,
    this.onTap,
    this.columns,
    this.minTileExtent = 72,
    this.selectionMode = false,
    this.selectedIds = const {},
    this.onSelectionChanged,
    this.imageProvider = wsNetworkPhotoImage,
    this.reloadToken = 0,
    this.extraTiles = const {},
  });

  final List<ServiceOrderPhoto> photos;
  final String semanticsPrefix;
  final ValueChanged<ServiceOrderPhoto>? onTap;

  /// Colunas fixas; sem valor, cabem quantas tiverem [minTileExtent]
  /// (mínimo 3, máximo 6).
  final int? columns;
  final double minTileExtent;
  final bool selectionMode;
  final Set<int> selectedIds;
  final void Function(ServiceOrderPhoto photo, bool selected)?
  onSelectionChanged;
  final WsPhotoImageProvider imageProvider;

  /// Quando muda, miniaturas que falharam ao carregar tentam de novo mesmo que
  /// a URL não tenha mudado.
  final int reloadToken;
  final Map<PhotoCategory, List<Widget>> extraTiles;

  @override
  Widget build(BuildContext context) {
    final ordered = orderPhotosForDisplay(photos);
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = columns ?? _autoColumns(constraints.maxWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final category in PhotoCategory.values)
              if (ordered.any((p) => p.category == category) ||
                  (extraTiles[category]?.isNotEmpty ?? false))
                _CategoryGroup(
                  key: ValueKey(category),
                  category: category,
                  columns: cols,
                  children: [
                    for (final photo in ordered.where(
                      (p) => p.category == category,
                    ))
                      WsPhotoThumbnail(
                        key: ValueKey(photo.id),
                        photo: photo,
                        semanticsIdentifier:
                            '$semanticsPrefix.photo.${photo.id}',
                        imageProvider: imageProvider,
                        reloadToken: reloadToken,
                        selectionMode: selectionMode,
                        selected: selectedIds.contains(photo.id),
                        onTap: selectionMode
                            ? (onSelectionChanged == null
                                  ? null
                                  : () => onSelectionChanged!(
                                      photo,
                                      !selectedIds.contains(photo.id),
                                    ))
                            : (onTap == null ? null : () => onTap!(photo)),
                      ),
                    ...?extraTiles[category],
                  ],
                ),
          ],
        );
      },
    );
  }

  int _autoColumns(double width) {
    if (!width.isFinite) return 4;
    const gap = WsSpacing.sm;
    final fit = ((width + gap) / (minTileExtent + gap)).floor();
    return math.min(6, math.max(3, fit));
  }
}

class _CategoryGroup extends StatelessWidget {
  const _CategoryGroup({
    super.key,
    required this.category,
    required this.columns,
    required this.children,
  });

  final PhotoCategory category;
  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: WsSpacing.sm),
          child: Row(
            spacing: 6,
            children: [
              Icon(category.icon, size: 15, color: WsColors.textMuted),
              Text(
                category.label.toUpperCase(),
                style: WsTextStyles.badge.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: WsColors.textSecondary,
                ),
              ),
              Text(
                '(${children.length})',
                style: WsTextStyles.badge.copyWith(
                  fontSize: 11.5,
                  color: WsColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        _TileRow(columns: columns, children: children),
      ],
    );
  }
}

/// Linhas de quadrados iguais com [columns] colunas.
class _TileRow extends StatelessWidget {
  const _TileRow({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = WsSpacing.sm;
        final extent = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children)
              SizedBox.square(dimension: extent, child: child),
          ],
        );
      },
    );
  }
}

/// Miniatura de uma foto: imagem, legenda (técnico · data) no hover e, no
/// modo de seleção, o marcador de selecionada.
class WsPhotoThumbnail extends StatefulWidget {
  const WsPhotoThumbnail({
    super.key,
    required this.photo,
    required this.semanticsIdentifier,
    this.onTap,
    this.selectionMode = false,
    this.selected = false,
    this.imageProvider = wsNetworkPhotoImage,
    this.reloadToken = 0,
  });

  final ServiceOrderPhoto photo;
  final String semanticsIdentifier;
  final VoidCallback? onTap;
  final bool selectionMode;
  final bool selected;
  final WsPhotoImageProvider imageProvider;
  final int reloadToken;

  @override
  State<WsPhotoThumbnail> createState() => _WsPhotoThumbnailState();
}

class _WsPhotoThumbnailState extends State<WsPhotoThumbnail> {
  bool _hover = false;
  bool _hadError = false;
  int _retryAttempt = 0;

  @override
  void didUpdateWidget(WsPhotoThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.photo.thumbnailUrl != oldWidget.photo.thumbnailUrl) {
      _hadError = false;
    } else if (widget.reloadToken != oldWidget.reloadToken && _hadError) {
      _hadError = false;
      _retryAttempt++;
      unawaited(widget.imageProvider(widget.photo.thumbnailUrl).evict());
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photo;
    final caption = photoCaption(photo, short: true);
    return Semantics(
      identifier: widget.semanticsIdentifier,
      button: widget.onTap != null,
      selected: widget.selectionMode ? widget.selected : null,
      label: '${photo.category.label}, $caption',
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        cursor: widget.onTap == null
            ? MouseCursor.defer
            : SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(WsRadius.sm),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: WsColors.surfaceSubtle),
                Image(
                  key: ValueKey(_retryAttempt),
                  image: widget.imageProvider(photo.thumbnailUrl),
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  frameBuilder: (_, child, frame, _) {
                    if (frame != null) _hadError = false;
                    return child;
                  },
                  errorBuilder: (_, _, _) {
                    _hadError = true;
                    return const _ImagePlaceholder();
                  },
                ),
                if (_hover && !widget.selectionMode)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: _Caption(text: caption),
                  ),
                if (widget.selectionMode && widget.selected)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(WsRadius.sm),
                      border: Border.all(color: WsColors.primary, width: 3),
                    ),
                  ),
                if (widget.selectionMode)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: _SelectionMark(selected: widget.selected),
                  ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(WsRadius.sm),
                    border: Border.all(color: WsColors.border),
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

/// "Técnico · dd/MM/yyyy HH:mm" (curto: "Técnico · dd/MM HH:mm"), no
/// horário local; o técnico pode faltar.
String photoCaption(ServiceOrderPhoto photo, {bool short = false}) {
  final date = DateFormat(
    short ? 'dd/MM HH:mm' : 'dd/MM/yyyy HH:mm',
  ).format(photo.createdAt.toLocal());
  final name = photo.technician?.name;
  return name == null ? date : '$name · $date';
}

class _Caption extends StatelessWidget {
  const _Caption({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            WsColors.textPrimary.withValues(alpha: 0),
            WsColors.textPrimary.withValues(alpha: 0.65),
          ],
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: WsColors.onPrimary,
        ),
      ),
    );
  }
}

class _SelectionMark extends StatelessWidget {
  const _SelectionMark({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Não marcada: só o contorno (mockup mobile-select).
        color: selected ? WsColors.primary : null,
        border: Border.all(color: WsColors.onPrimary, width: 2),
      ),
      child: selected
          ? const Icon(Icons.check, size: 15, color: WsColors.onPrimary)
          : null,
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: WsColors.surfaceSubtle,
      child: Center(
        child: Icon(Icons.image_outlined, size: 26, color: WsColors.textMuted),
      ),
    );
  }
}

/// Esqueleto de carregamento da grade: [groups] grupos de [columns]
/// quadrados com shimmer.
class WsPhotoGridSkeleton extends StatelessWidget {
  const WsPhotoGridSkeleton({super.key, this.groups = 2, this.columns = 4});

  final int groups;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var g = 0; g < groups; g++) ...[
          const Padding(
            padding: EdgeInsets.only(top: 14, bottom: WsSpacing.sm),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ShimmerContainer(width: 80, height: 12, borderRadius: 6),
            ),
          ),
          _TileRow(
            columns: columns,
            children: [
              for (var i = 0; i < columns; i++)
                const ShimmerContainer(borderRadius: WsRadius.sm),
            ],
          ),
        ],
      ],
    );
  }
}
