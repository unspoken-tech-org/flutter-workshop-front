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
    final s = size.width / 24;
    canvas.scale(s, s);

    // Balão: anel com cauda.
    final bubble = Path()
      ..addOval(Rect.fromCircle(center: const Offset(12.2, 11.8), radius: 10))
      ..moveTo(3.6, 16.4)
      ..lineTo(2, 22)
      ..lineTo(7.8, 20.5)
      ..close();
    canvas.drawPath(bubble, Paint()..color = color);
    canvas.drawCircle(
      const Offset(12.2, 11.8),
      8.2,
      Paint()..color = Colors.white,
    );

    // Fone.
    final handset = Path()
      ..moveTo(9.1, 7.2)
      ..cubicTo(8.7, 7.2, 8.0, 7.5, 7.7, 8.4)
      ..cubicTo(7.3, 9.6, 7.9, 11.4, 9.4, 13.1)
      ..cubicTo(11.0, 14.9, 13.2, 16.3, 14.9, 16.6)
      ..cubicTo(15.9, 16.8, 16.7, 16.2, 16.9, 15.6)
      ..cubicTo(17.0, 15.2, 17.0, 14.9, 16.8, 14.7)
      ..lineTo(15.0, 13.8)
      ..cubicTo(14.7, 13.7, 14.4, 13.8, 14.3, 14.0)
      ..lineTo(13.7, 14.7)
      ..cubicTo(12.4, 14.1, 11.1, 12.9, 10.4, 11.6)
      ..lineTo(11.0, 10.9)
      ..cubicTo(11.2, 10.7, 11.2, 10.4, 11.1, 10.1)
      ..lineTo(10.3, 7.9)
      ..cubicTo(10.1, 7.4, 9.7, 7.2, 9.1, 7.2)
      ..close();
    canvas.drawPath(handset, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WhatsAppPainter oldDelegate) =>
      oldDelegate.color != color;
}
