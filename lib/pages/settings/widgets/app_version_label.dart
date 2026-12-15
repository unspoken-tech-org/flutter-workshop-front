import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_fonts.dart';
import 'package:flutter_workshop_front/core/design/ws_spacing.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:flutter_workshop_front/core/logging/app_logger.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Texto discreto e centralizado com a versão instalada do app.
///
/// A versão é lida uma única vez. Enquanto carrega, ou se a leitura falhar,
/// nada aparece e a tela segue normalmente.
class AppVersionLabel extends StatefulWidget {
  const AppVersionLabel({
    super.key,
    this.releaseTag = '',
    this.loader = PackageInfo.fromPlatform,
  });

  /// Tag do build (`vX.Y.Z-rc.N`). Quando existe, é ela que aparece: o
  /// [PackageInfo] só conhece X.Y.Z e mostraria o mesmo número em todo RC.
  final String releaseTag;

  /// Fonte da versão; injetável para os testes.
  final Future<PackageInfo> Function() loader;

  @override
  State<AppVersionLabel> createState() => _AppVersionLabelState();
}

class _AppVersionLabelState extends State<AppVersionLabel> {
  late final Future<String?> _version;

  @override
  void initState() {
    super.initState();
    _version = _loadVersion();
  }

  Future<String?> _loadVersion() async {
    final tag = widget.releaseTag;
    if (tag.isNotEmpty) return tag.replaceFirst(RegExp('^v'), '');
    try {
      final info = await widget.loader();
      return info.version;
    } catch (error, stackTrace) {
      AppLogger.warning(
        'AppVersion',
        'falha ao ler a versão instalada',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _version,
      builder: (context, snapshot) {
        final version = snapshot.data;
        if (version == null || version.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: WsSpacing.sm),
          child: Semantics(
            identifier: 'settings.appVersion',
            child: Text(
              'Versão $version',
              textAlign: TextAlign.center,
              style: WsTextStyles.labelMd.copyWith(
                fontFamily: WsFonts.mono,
                color: WsColors.textMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        );
      },
    );
  }
}
