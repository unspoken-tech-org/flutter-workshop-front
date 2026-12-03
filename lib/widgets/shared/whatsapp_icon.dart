import 'package:flutter/material.dart';

/// Logo do WhatsApp desenhado em `CustomPaint` (sem dependência de SVG).
///
/// Balão circular com "cauda" no canto inferior esquerdo e o fone ao centro,
/// numa grade de 24x24 escalada para [size].
class WhatsAppIcon extends StatelessWidget {
  const WhatsAppIcon({super.key, this.size = 16, this.color = brandGreen});

  static const Color brandGreen = Color(0xFF25D366);

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _WhatsAppPainter(color)),
    );
  }
}

class _WhatsAppPainter extends CustomPainter {
  _WhatsAppPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24;
    final sy = size.height / 24;
    canvas.save();
    canvas.scale(sx, sy);

    final paint = Paint()
      ..color = color
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    // Balão oficial do WhatsApp em grade 24x24 com recorte interno transparente
    // (PathFillType.evenOdd), preservando anti-aliasing em qualquer fundo.
    final bubble = Path()
      ..fillType = PathFillType.evenOdd
      // Contorno externo com cauda inferior esquerda.
      ..moveTo(12.031, 2.0)
      ..cubicTo(6.506, 2.0, 2.012, 6.494, 2.012, 12.019)
      ..cubicTo(2.012, 13.785, 2.474, 15.509, 3.351, 17.029)
      ..lineTo(2.0, 22.0)
      ..lineTo(7.098, 20.663)
      ..cubicTo(8.569, 21.466, 10.226, 21.967, 12.031, 21.967)
      ..lineTo(12.035, 21.967)
      ..cubicTo(17.559, 21.967, 22.054, 17.473, 22.054, 11.948)
      ..cubicTo(22.054, 9.276, 21.015, 6.764, 19.12, 4.88)
      ..cubicTo(17.226, 2.996, 14.707, 2.0, 12.031, 2.0)
      ..close()
      // Recorte interno acompanhando o contorno e a cauda.
      ..moveTo(12.035, 20.275)
      ..lineTo(12.032, 20.275)
      ..cubicTo(10.54, 20.275, 9.077, 19.874, 7.796, 19.117)
      ..lineTo(7.492, 18.937)
      ..lineTo(4.467, 19.73)
      ..lineTo(5.274, 16.781)
      ..lineTo(5.076, 16.466)
      ..cubicTo(4.242, 15.139, 3.801, 13.604, 3.801, 12.019)
      ..cubicTo(3.801, 7.431, 7.534, 3.698, 12.127, 3.698)
      ..cubicTo(14.349, 3.698, 16.438, 4.564, 18.015, 6.139)
      ..cubicTo(19.591, 7.715, 20.452, 9.805, 20.452, 12.023)
      ..cubicTo(20.45, 16.612, 16.717, 20.275, 12.035, 20.275)
      ..close();
    canvas.drawPath(bubble, paint);

    // Fone oficial centralizado dentro do balão.
    final handset = Path()
      ..moveTo(16.597, 14.041)
      ..cubicTo(16.347, 13.916, 15.117, 13.311, 14.888, 13.228)
      ..cubicTo(14.659, 13.144, 14.492, 13.103, 14.325, 13.353)
      ..cubicTo(14.158, 13.603, 13.679, 14.166, 13.533, 14.333)
      ..cubicTo(13.387, 14.5, 13.241, 14.521, 12.991, 14.396)
      ..cubicTo(12.741, 14.271, 11.935, 14.007, 10.98, 13.155)
      ..cubicTo(10.237, 12.492, 9.735, 11.673, 9.589, 11.423)
      ..cubicTo(9.443, 11.173, 9.573, 11.038, 9.699, 10.913)
      ..cubicTo(9.811, 10.801, 9.949, 10.621, 10.074, 10.475)
      ..cubicTo(10.199, 10.329, 10.241, 10.225, 10.324, 10.058)
      ..cubicTo(10.407, 9.891, 10.366, 9.745, 10.303, 9.62)
      ..cubicTo(10.24, 9.495, 9.74, 8.265, 9.532, 7.765)
      ..cubicTo(9.329, 7.278, 9.122, 7.344, 8.969, 7.336)
      ..cubicTo(8.823, 7.329, 8.656, 7.327, 8.489, 7.327)
      ..cubicTo(8.322, 7.327, 8.051, 7.39, 7.822, 7.64)
      ..cubicTo(7.593, 7.89, 6.947, 8.495, 6.947, 9.725)
      ..cubicTo(6.947, 10.955, 7.843, 12.143, 7.968, 12.31)
      ..cubicTo(8.093, 12.477, 9.731, 15.002, 12.24, 16.085)
      ..cubicTo(12.837, 16.343, 13.303, 16.497, 13.666, 16.612)
      ..cubicTo(14.265, 16.802, 14.81, 16.775, 15.241, 16.711)
      ..cubicTo(15.722, 16.639, 16.721, 16.106, 16.929, 15.522)
      ..cubicTo(17.137, 14.938, 17.137, 14.438, 17.075, 14.333)
      ..cubicTo(17.012, 14.229, 16.846, 14.166, 16.597, 14.041)
      ..close();
    canvas.drawPath(handset, paint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(_WhatsAppPainter oldDelegate) =>
      oldDelegate.color != color;
}
