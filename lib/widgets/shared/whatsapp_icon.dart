import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_brand_colors.dart';

/// Ícone vetorial do WhatsApp calibrado para nitidez em monitores 1x.
///
/// Usa balão pleno (28×28 sem margem interna) em verde sólido de maior
/// contraste (`#1C9E4F`, ~3,5:1 contra branco) e fone com bordas retas
/// dimensionado sempre em tamanho par (`side / 2` arredondado) para reduzir
/// borramento subpixel em 16–32px.
class WhatsAppIcon extends StatelessWidget {
  const WhatsAppIcon({super.key, this.size = 24});

  /// Lado do quadrado do ícone. O balão ocupa toda a área sem margem interna.
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: const CustomPaint(painter: _WhatsAppPainter()),
    );
  }
}

class _WhatsAppPainter extends CustomPainter {
  const _WhatsAppPainter();

  /// Contorno do balão em 28×28, sem margem interna.
  static final Path _bubblePath = Path()
    ..moveTo(14, 28)
    ..cubicTo(21.732, 28, 28, 21.732, 28, 14)
    ..cubicTo(28, 6.268, 21.732, 0, 14, 0)
    ..cubicTo(6.268, 0, 0, 6.268, 0, 14)
    ..cubicTo(0, 16.511, 0.661, 18.867, 1.818, 20.905)
    ..lineTo(0, 28)
    ..lineTo(7.315, 26.304)
    ..cubicTo(9.301, 27.385, 11.579, 28, 14, 28)
    ..close();

  /// Fone em 18×18, com bordas externas retas para encaixe limpo em pixels.
  static final Path _handsetPath = Path()
    ..moveTo(4.72, 6.69)
    ..relativeCubicTo(1.44, 2.83, 3.76, 5.14, 6.59, 6.59)
    ..relativeLineTo(1.1, -1.1)
    ..relativeCubicTo(0.27, -0.27, 0.67, -0.36, 1.02, -0.24)
    ..relativeCubicTo(1.12, 0.37, 2.33, 0.57, 3.57, 0.57)
    ..relativeCubicTo(0.55, 0, 1, 0.45, 1, 1)
    ..lineTo(18, 17)
    ..relativeCubicTo(0, 0.55, -0.45, 1, -1, 1)
    ..relativeCubicTo(-9.39, 0, -17, -7.61, -17, -17)
    ..relativeCubicTo(0, -0.55, 0.45, -1, 1, -1)
    ..relativeLineTo(3.5, 0)
    ..relativeCubicTo(0.55, 0, 1, 0.45, 1, 1)
    ..relativeCubicTo(0, 1.25, 0.2, 2.45, 0.57, 3.57)
    ..relativeCubicTo(0.11, 0.35, 0.03, 0.74, -0.25, 1.02)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    if (side <= 0) return;

    canvas.save();
    canvas.scale(side / 28);
    canvas.drawPath(
      _bubblePath,
      Paint()
        ..color = WsBrandColors.whatsappBubble
        ..isAntiAlias = true
        ..style = PaintingStyle.fill,
    );
    canvas.restore();

    // Metade do ícone, arredondada para par: 16→8, 20→10, 22→12, 24→12, 28→14.
    final handset = 2.0 * math.max(1, (side / 4).round());
    final inset = (side - handset) / 2;
    canvas.save();
    canvas.translate(inset, inset);
    canvas.scale(handset / 18);
    canvas.drawPath(
      _handsetPath,
      Paint()
        ..color = WsBrandColors.whatsappGlyph
        ..isAntiAlias = true
        ..style = PaintingStyle.fill,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WhatsAppPainter oldDelegate) => false;
}
