import 'package:flutter/material.dart';

/// Cores de marcas de terceiros. Ficam fora da paleta "Bancada" porque
/// representam a identidade da marca, não um papel do Design System.
abstract final class WsBrandColors {
  /// Gradiente do logo oficial do WhatsApp (início/fim) e anel de sombra.
  static const Color whatsappGradientStart = Color(0xFF5BD066);
  static const Color whatsappGradientEnd = Color(0xFF27B43E);
  static const Color whatsappShadow = Color(0xFFBFC8D0);

  /// Verde-petróleo do WhatsApp para texto/ícone de ação.
  static const Color whatsappTeal = Color(0xFF128C7E);

  /// Branco do balão e do telefone do logo.
  static const Color whatsappGlyph = Color(0xFFFFFFFF);
}
