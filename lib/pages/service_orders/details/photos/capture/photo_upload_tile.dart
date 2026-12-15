import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/models/service_order_photo/service_order_photo.dart';
import 'package:flutter_workshop_front/pages/service_orders/details/photos/capture/order_photo_uploads_controller.dart';
import 'package:flutter_workshop_front/widgets/design_system/ws_photo_grid.dart';

const _prefix = 'orderDetails.photos';

/// Miniaturas dos envios, por categoria, para o fim de cada grupo da grade.
Map<PhotoCategory, List<Widget>> photoUploadTiles(
  OrderPhotoUploadsController uploads,
) {
  final tiles = <PhotoCategory, List<Widget>>{};
  for (final upload in uploads.uploads) {
    (tiles[upload.category] ??= []).add(
      PhotoUploadTile(
        key: ValueKey('upload.${upload.localId}'),
        upload: upload,
        onRetry: () => uploads.retry(upload.localId),
        onDiscard: () => uploads.discard(upload.localId),
      ),
    );
  }
  return tiles;
}

/// Miniatura de um envio: "Preparando…", "Enviando n%" com barra, ou
/// "Falha no envio" com "Tentar de novo" e descartar.
class PhotoUploadTile extends StatelessWidget {
  const PhotoUploadTile({
    super.key,
    required this.upload,
    required this.onRetry,
    required this.onDiscard,
  });

  final PhotoUpload upload;
  final VoidCallback onRetry;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final id = '$_prefix.upload.${upload.number}';
    final thumbnail = upload.thumbnail;
    final failed = upload.status == PhotoUploadStatus.failed;
    const veilText = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      color: WsColors.onPrimary,
    );
    final percent = (upload.progress * 100).floor();
    final label = switch (upload.status) {
      PhotoUploadStatus.preparing => 'Preparando…',
      PhotoUploadStatus.sending => 'Enviando $percent%',
      PhotoUploadStatus.failed => 'Falha no envio',
      PhotoUploadStatus.discarding => 'Descartando…',
    };
    return Semantics(
      identifier: id,
      container: true,
      label: '${upload.category.label}, $label',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(WsRadius.sm),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: WsColors.textSecondary),
            if (thumbnail != null)
              Image.memory(
                thumbnail,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ColoredBox(
              color: failed
                  ? WsColors.dangerText.withValues(alpha: 0.82)
                  : WsColors.textPrimary.withValues(alpha: 0.55),
            ),
            Padding(
              padding: const EdgeInsets.all(4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  Icon(
                    switch (upload.status) {
                      PhotoUploadStatus.preparing => Icons.hourglass_top,
                      PhotoUploadStatus.sending => Icons.cloud_upload_outlined,
                      PhotoUploadStatus.failed => Icons.error_outline,
                      PhotoUploadStatus.discarding => Icons.delete_outline,
                    },
                    size: 20,
                    color: WsColors.onPrimary,
                  ),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: veilText,
                  ),
                  if (!failed)
                    FractionallySizedBox(
                      widthFactor: 0.7,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(WsRadius.pill),
                        child: LinearProgressIndicator(
                          value: upload.status == PhotoUploadStatus.sending
                              ? upload.progress
                              : null,
                          minHeight: 4,
                          color: WsColors.onPrimary,
                          backgroundColor: WsColors.onPrimary.withValues(
                            alpha: 0.3,
                          ),
                        ),
                      ),
                    ),
                  if (failed && upload.canRetry)
                    Semantics(
                      identifier: '$id.retry',
                      button: true,
                      child: Material(
                        color: WsColors.surface,
                        borderRadius: BorderRadius.circular(WsRadius.xs),
                        child: InkWell(
                          mouseCursor: SystemMouseCursors.click,
                          onTap: onRetry,
                          borderRadius: BorderRadius.circular(WsRadius.xs),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 4,
                            ),
                            // Cabe inteiro na miniatura de 3 colunas.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 3,
                                children: [
                                  const Icon(
                                    Icons.refresh,
                                    size: 13,
                                    color: WsColors.dangerText,
                                  ),
                                  Text(
                                    'Tentar de novo',
                                    maxLines: 1,
                                    style: WsTextStyles.badge.copyWith(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: WsColors.dangerText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (failed)
              Positioned(
                top: 2,
                right: 2,
                child: Semantics(
                  identifier: '$id.discard',
                  child: IconButton(
                    tooltip: 'Descartar',
                    onPressed: onDiscard,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 28,
                    ),
                    icon: const Icon(
                      Icons.close,
                      size: 16,
                      color: WsColors.onPrimary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "n foto(s) não foi/foram enviada(s). Toque em Tentar de novo na
/// miniatura." acima da grade.
class PhotoUploadFailedNotice extends StatelessWidget {
  const PhotoUploadFailedNotice({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final style = WsTextStyles.bodySmall.copyWith(
      fontSize: 13,
      color: WsColors.dangerText,
    );
    return Semantics(
      identifier: '$_prefix.uploadFailedNotice',
      child: Container(
        margin: const EdgeInsets.only(top: WsSpacing.md),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: WsColors.dangerTint,
          borderRadius: BorderRadius.circular(WsRadius.sm),
          border: Border.all(color: WsColors.dangerBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: WsSpacing.sm,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 17,
              color: WsColors.dangerText,
            ),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: style,
                  children: [
                    TextSpan(
                      text: count == 1
                          ? '1 foto não foi enviada. Toque em '
                          : '$count fotos não foram enviadas. Toque em ',
                    ),
                    const TextSpan(
                      text: 'Tentar de novo',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const TextSpan(text: ' na miniatura.'),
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
