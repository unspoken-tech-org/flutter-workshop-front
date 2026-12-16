import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';
import 'package:flutter_workshop_front/core/design/ws_radius.dart';
import 'package:material_symbols_icons/symbols.dart';

/// Botão flutuante do Design System "Bancada" (Stitch: 56×56, raio 16px,
/// primário com ícone `add`). Usado no celular para "Nova OS".
class WsFab extends StatelessWidget {
  final String semanticsIdentifier;
  final String tooltip;
  final VoidCallback onPressed;
  final IconData icon;

  const WsFab({
    super.key,
    required this.semanticsIdentifier,
    required this.tooltip,
    required this.onPressed,
    this.icon = Symbols.add,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsIdentifier,
      button: true,
      child: FloatingActionButton(
        onPressed: onPressed,
        tooltip: tooltip,
        backgroundColor: WsColors.primary,
        foregroundColor: WsColors.onPrimary,
        elevation: 4,
        highlightElevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WsRadius.lg),
        ),
        child: Icon(icon, size: 24),
      ),
    );
  }
}
