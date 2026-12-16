import 'package:flutter/material.dart';

/// Ícone do WhatsApp pré-rasterizado em alta resolução (256×256) com
/// antialiasing suave em todas as plataformas — inclusive Linux Desktop OpenGL
/// sem MSAA, onde `canvas.drawPath` com curvas Bézier renderiza serrilhado.
class WhatsAppIcon extends StatelessWidget {
  const WhatsAppIcon({super.key, this.size = 18});

  static const String assetPath = 'assets/images/whatsapp_icon.png';

  /// Lado do quadrado do ícone.
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        filterQuality: FilterQuality.medium,
        isAntiAlias: true,
        excludeFromSemantics: true,
      ),
    );
  }
}
