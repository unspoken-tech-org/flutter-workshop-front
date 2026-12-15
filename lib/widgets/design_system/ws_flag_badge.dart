import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_text_styles.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Marcação de OS: selo **Urgente** (vermelho, `hourglass_top`) ou
/// **Revisão** (violeta, `history`). Não é status, por isso usa canto de 6px.
enum WsFlag { urgent, revision }

/// Selo compacto (só ícone + tooltip, 24×24) ou com rótulo (`Urgente` /
/// `Revisão`), conforme o Stitch.
class WsFlagBadge extends StatelessWidget {
  final WsFlag flag;

  /// `true` mostra apenas o ícone (24×24) com tooltip; `false` inclui o
  /// rótulo ao lado.
  final bool compact;

  const WsFlagBadge({super.key, required this.flag, this.compact = false});

  const WsFlagBadge.urgent({super.key, this.compact = false})
    : flag = WsFlag.urgent;

  const WsFlagBadge.revision({super.key, this.compact = false})
    : flag = WsFlag.revision;

  Color get _foreground => switch (flag) {
    WsFlag.urgent => WsColors.danger,
    WsFlag.revision => WsColors.violet,
  };

  Color get _background => switch (flag) {
    WsFlag.urgent => WsColors.dangerTint,
    WsFlag.revision => WsColors.violetTint,
  };

  Color get _border => switch (flag) {
    WsFlag.urgent => WsColors.dangerBorder,
    WsFlag.revision => WsColors.violetBorder,
  };

  IconData get _icon => switch (flag) {
    WsFlag.urgent => Symbols.hourglass_top,
    WsFlag.revision => Symbols.history,
  };

  String get _label => switch (flag) {
    WsFlag.urgent => 'Urgente',
    WsFlag.revision => 'Revisão',
  };

  String get _tooltip => switch (flag) {
    WsFlag.urgent => 'Urgente',
    WsFlag.revision => 'Em revisão',
  };

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: _background,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: _border),
    );
    final icon = Icon(_icon, size: compact ? 14 : 13, color: _foreground);

    if (compact) {
      return Tooltip(
        message: _tooltip,
        child: Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: decoration,
          child: icon,
        ),
      );
    }

    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: decoration,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          icon,
          Text(
            _label,
            style: WsTextStyles.labelMd.copyWith(color: _foreground),
          ),
        ],
      ),
    );
  }
}
