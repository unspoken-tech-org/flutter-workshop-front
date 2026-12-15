import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_brand_colors.dart';

/// Ícone vetorial limpo do WhatsApp (`viewBox="0 0 32 32"`).
///
/// Usa o contorno externo plano do balão verde com gradiente + fone branco
/// centralizado (sem anel branco/sombra cinza de 1px), garantindo bordas
/// nítidas e sem serrilhado em tamanhos pequenos (16–22px).
class WhatsAppIcon extends StatelessWidget {
  const WhatsAppIcon({super.key, this.size = 18});

  /// Lado do quadro 32x32 do SVG. O desenho ocupa 28 dessas unidades (2..30).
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

  static const double _viewBox = 32;

  // Cores da marca (identidade oficial, não tokens do DS).
  static const Color _gradientStart = WsBrandColors.whatsappGradientStart;
  static const Color _gradientEnd = WsBrandColors.whatsappGradientEnd;

  /// Balão preenchido com o gradiente `#5BD066 -> #27B43E` ocupando todo o
  /// contorno 2..30 para manter nitidez em 16–22px.
  static final Path _bubblePath = Path()
    ..moveTo(16, 30)
    ..cubicTo(23.732, 30, 30, 23.732, 30, 16)
    ..cubicTo(30, 8.26801, 23.732, 2, 16, 2)
    ..cubicTo(8.26801, 2, 2, 8.26801, 2, 16)
    ..cubicTo(2, 18.5109, 2.661, 20.8674, 3.81847, 22.905)
    ..lineTo(2, 30)
    ..lineTo(9.31486, 28.3038)
    ..cubicTo(11.3014, 29.3854, 13.5789, 30, 16, 30)
    ..close();

  /// `<path fill="white">`: fone oficial dentro do balão.
  static final Path _handsetPath = Path()
    ..moveTo(12.5, 9.49989)
    ..cubicTo(12.1672, 8.83131, 11.6565, 8.8905, 11.1407, 8.8905)
    ..cubicTo(10.2188, 8.8905, 8.78125, 9.99478, 8.78125, 12.05)
    ..cubicTo(8.78125, 13.7343, 9.52345, 15.578, 12.0244, 18.3361)
    ..cubicTo(14.438, 20.9979, 17.6094, 22.3748, 20.2422, 22.3279)
    ..cubicTo(22.875, 22.2811, 23.4167, 20.0154, 23.4167, 19.2503)
    ..cubicTo(23.4167, 18.9112, 23.2062, 18.742, 23.0613, 18.696)
    ..cubicTo(22.1641, 18.2654, 20.5093, 17.4631, 20.1328, 17.3124)
    ..cubicTo(19.7563, 17.1617, 19.5597, 17.3656, 19.4375, 17.4765)
    ..cubicTo(19.0961, 17.8018, 18.4193, 18.7608, 18.1875, 18.9765)
    ..cubicTo(17.9558, 19.1922, 17.6103, 19.083, 17.4665, 19.0015)
    ..cubicTo(16.9374, 18.7892, 15.5029, 18.1511, 14.3595, 17.0426)
    ..cubicTo(12.9453, 15.6718, 12.8623, 15.2001, 12.5959, 14.7803)
    ..cubicTo(12.3828, 14.4444, 12.5392, 14.2384, 12.6172, 14.1483)
    ..cubicTo(12.9219, 13.7968, 13.3426, 13.254, 13.5313, 12.9843)
    ..cubicTo(13.7199, 12.7145, 13.5702, 12.305, 13.4803, 12.05)
    ..cubicTo(13.0938, 10.953, 12.7663, 10.0347, 12.5, 9.49989)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / _viewBox;
    if (scale <= 0) return;

    canvas.save();
    canvas.scale(scale);

    canvas.drawPath(
      _bubblePath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(26.5, 7),
          const Offset(4, 28),
          const [_gradientStart, _gradientEnd],
        )
        ..isAntiAlias = true
        ..style = PaintingStyle.fill,
    );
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
